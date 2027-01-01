const { before, after, test } = require('node:test');
const { initializeTestEnvironment, assertSucceeds, assertFails } = require('@firebase/rules-unit-testing');
const { doc, getDoc, setDoc, updateDoc, Timestamp, serverTimestamp } = require('firebase/firestore');
const fs = require('node:fs');

let env;
const projectId = 'demo-friends-family';
const chatId = 'private-a-b';
const messageId = 'message-1';
const now = Timestamp.fromMillis(1700000000000);

before(async () => {
  env = await initializeTestEnvironment({
    projectId,
    firestore: { rules: fs.readFileSync('../firebase/firestore.rules', 'utf8') },
  });
  await env.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'chats', chatId), {
      type: 'private', memberIds: ['user-a', 'user-b'],
      createdAt: now, updatedAt: now,
    });
    await setDoc(doc(db, 'chats', chatId, 'messages', messageId), {
      senderId: 'user-a', type: 'text', text: 'hello', createdAt: now,
      deliveredTo: ['user-a'], readBy: ['user-a'],
    });
  });
});

after(async () => { await env.cleanup(); });

test('chat members can read; outsiders cannot', async () => {
  const member = env.authenticatedContext('user-b').firestore();
  await assertSucceeds(getDoc(doc(member, 'chats', chatId, 'messages', messageId)));
  const outsider = env.authenticatedContext('user-c').firestore();
  await assertFails(getDoc(doc(outsider, 'chats', chatId, 'messages', messageId)));
});

test('sender can edit own message; recipient cannot edit it', async () => {
  const sender = env.authenticatedContext('user-a').firestore();
  await assertSucceeds(updateDoc(doc(sender, 'chats', chatId, 'messages', messageId), {
    text: 'edited', editedAt: now, editedBy: 'user-a',
  }));
  const recipient = env.authenticatedContext('user-b').firestore();
  await assertFails(updateDoc(doc(recipient, 'chats', chatId, 'messages', messageId), {
    text: 'tampered', editedAt: now, editedBy: 'user-b',
  }));
});

test('member can pin; member can delete for self only', async () => {
  const recipient = env.authenticatedContext('user-b').firestore();
  const ref = doc(recipient, 'chats', chatId, 'messages', messageId);
  await assertSucceeds(updateDoc(ref, { pinnedAt: now, pinnedBy: 'user-b' }));
  await assertSucceeds(updateDoc(ref, { deletedFor: ['user-b'] }));
  await assertFails(updateDoc(ref, { deletedFor: ['user-b', 'user-a'] }));
});

test('recipient can append only own delivered and read receipts', async () => {
  const recipient = env.authenticatedContext('user-b').firestore();
  const ref = doc(recipient, 'chats', chatId, 'messages', messageId);
  await assertSucceeds(updateDoc(ref, { deliveredTo: ['user-a', 'user-b'] }));
  await assertSucceeds(updateDoc(ref, { readBy: ['user-a', 'user-b'] }));
  await assertFails(updateDoc(ref, { deliveredTo: ['user-a', 'user-b', 'user-c'] }));
});

test('reaction can only be written under the caller UID', async () => {
  const member = env.authenticatedContext('user-b').firestore();
  const own = doc(member, 'chats', chatId, 'messages', messageId, 'reactions', 'user-b');
  await assertSucceeds(setDoc(own, { uid: 'user-b', emoji: '👍', updatedAt: now }));
  const other = doc(member, 'chats', chatId, 'messages', messageId, 'reactions', 'user-a');
  await assertFails(setDoc(other, { uid: 'user-a', emoji: '❤️', updatedAt: now }));
});


test('sendText transaction is allowed for private and group chats', async () => {
  const groupChatId = 'group-a-b';
  await env.withSecurityRulesDisabled(async (ctx) => {
    await setDoc(doc(ctx.firestore(), 'chats', groupChatId), {
      type: 'group',
      name: 'Test group',
      description: '',
      ownerId: 'user-a',
      adminIds: ['user-a'],
      memberIds: ['user-a', 'user-b'],
      createdAt: now,
      updatedAt: now,
    });
  });

  const db = env.authenticatedContext('user-a').firestore();
  for (const id of [chatId, groupChatId]) {
    await db.runTransaction(async (transaction) => {
      const parent = doc(db, 'chats', id);
      const snapshot = await transaction.get(parent);
      if (!snapshot.exists) throw new Error('Missing test chat');
      const message = doc(db, 'chats', id, 'messages', 'sent-' + id);
      transaction.set(message, {
        senderId: 'user-a',
        type: 'text',
        text: 'transaction test',
        createdAt: serverTimestamp(),
        deliveredTo: ['user-a'],
        readBy: ['user-a'],
      });
      transaction.update(parent, {
        lastMessage: 'transaction test',
        lastMessageAt: serverTimestamp(),
        lastSenderId: 'user-a',
        updatedAt: serverTimestamp(),
      });
    });
  }
});
