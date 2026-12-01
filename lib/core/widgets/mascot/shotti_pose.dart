/// All 26 vector character states of Shotti the ghost-cat companion.
///
/// Generated SVGs live under `assets/mascot/svg/` via `tool/mascot/build_mascot.py`.
enum ShottiPose {
  // --- Full-body expressive poses ---
  poseFloaty('assets/mascot/svg/pose_floaty.svg', isHeadOnly: false),
  posePeekaboo('assets/mascot/svg/pose_peekaboo.svg', isHeadOnly: false),
  poseDreamer('assets/mascot/svg/pose_dreamer.svg', isHeadOnly: false),
  poseHappyWave('assets/mascot/svg/pose_happy_wave.svg', isHeadOnly: false),
  poseLittleBoo('assets/mascot/svg/pose_little_boo.svg', isHeadOnly: false),
  poseCurious('assets/mascot/svg/pose_curious.svg', isHeadOnly: false),
  poseHeartful('assets/mascot/svg/pose_heartful.svg', isHeadOnly: false),
  poseShyBoo('assets/mascot/svg/pose_shy_boo.svg', isHeadOnly: false),
  poseZoom('assets/mascot/svg/pose_zoom.svg', isHeadOnly: false),
  poseCozy('assets/mascot/svg/pose_cozy.svg', isHeadOnly: false),

  // --- Head-only compact expressions (for badges, avatars, and camera HUD pills) ---
  expHappy('assets/mascot/svg/exp_happy.svg', isHeadOnly: true),
  expExcited('assets/mascot/svg/exp_excited.svg', isHeadOnly: true),
  expWink('assets/mascot/svg/exp_wink.svg', isHeadOnly: true),
  expInLove('assets/mascot/svg/exp_in_love.svg', isHeadOnly: true),
  expFocused('assets/mascot/svg/exp_focused.svg', isHeadOnly: true),
  expThinking('assets/mascot/svg/exp_thinking.svg', isHeadOnly: true),
  expSurprised('assets/mascot/svg/exp_surprised.svg', isHeadOnly: true),
  expSleepy('assets/mascot/svg/exp_sleepy.svg', isHeadOnly: true),
  expProud('assets/mascot/svg/exp_proud.svg', isHeadOnly: true),
  expCheeky('assets/mascot/svg/exp_cheeky.svg', isHeadOnly: true),

  // --- In-app action moments ---
  actImport('assets/mascot/svg/act_import.svg', isHeadOnly: false),
  actOpacity('assets/mascot/svg/act_opacity.svg', isHeadOnly: false),
  actAlign('assets/mascot/svg/act_align.svg', isHeadOnly: false),
  actNailedIt('assets/mascot/svg/act_nailed_it.svg', isHeadOnly: false),
  actCapture('assets/mascot/svg/act_capture.svg', isHeadOnly: false),
  actSaved('assets/mascot/svg/act_saved.svg', isHeadOnly: false);

  const ShottiPose(this.assetPath, {required this.isHeadOnly});

  final String assetPath;
  final bool isHeadOnly;
}
