/// Ad placement policy and integration notes.
///
/// Required placements:
/// 1. Home banner
/// 2. Native ad between chat-list rows
/// 3. Sponsored story placement
/// 4. Profile banner
/// 5. Interstitial after audio call ends
/// 6. Interstitial after video call ends
///
/// Never request/show ads while an audio/video call is active or inside
/// private/group message content. Replace test IDs with your own AdMob IDs
/// only after app registration and policy review.
class AdService {
  static const placements = <String>[
    'home_banner',
    'chat_list_native',
    'story_sponsored',
    'profile_banner',
    'after_audio_call',
    'after_video_call',
  ];
}
