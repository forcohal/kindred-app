// ─── App Info ─────────────────────────────────────────────────────────────────
const String kAppName = 'Kindred';
const String kAppSlogan = 'Find people you vibe with';

// ─── API ──────────────────────────────────────────────────────────────────────
// FOR EMULATOR: use 'http://10.0.2.2:3000' (maps to localhost on host machine)
// FOR REAL DEVICES: replace with your machine's LAN IP, e.g. 'http://192.168.1.x:3000'
// Both devices must point to the SAME server URL to be matched.
// Run `hostname -I` on Linux/Mac to find your LAN IP.
const String kServerUrl = 'https://kindred-server-6xnm.onrender.com';

// ─── SharedPreferences Keys ───────────────────────────────────────────────────
const String kPrefOnboardingDone = 'onboarding_done';
const String kPrefDeviceId = 'device_id';
const String kPrefGender = 'gender';
const String kPrefShowGender = 'show_gender';
const String kPrefAboutTags = 'about_tags';
const String kPrefInterestTags = 'interest_tags';
const String kPrefLookingForTags = 'looking_for_tags';

// ─── Tags ─────────────────────────────────────────────────────────────────────
const Map<String, List<String>> kAboutTagGroups = {
  'Education / Profession': [
    'Engineering',
    'Medicine',
    'Law',
    'Business',
    'Design',
    'Arts',
    'Science',
    'Technology',
    'Education',
    'Finance',
    'Marketing',
    'Psychology',
    'Government',
    'Student',
    'Other',
  ],
  'Personality': [
    'Introvert',
    'Extrovert',
    'Ambitious',
    'Creative',
    'Analytical',
    'Overthinker',
    'Curious',
    'Funny',
    'Chill',
    'Optimistic',
    'Honest',
    'Adventurous',
    'Dreamer',
    'Good Listener',
  ],
};

const Map<String, List<String>> kInterestTagGroups = {
  'Study & Career': [
    'Engineering',
    'Medicine',
    'Law',
    'Business',
    'Startups',
    'Programming',
    'Finance',
  ],
  'Lifestyle': [
    'Fitness',
    'Travel',
    'Food',
    'Fashion',
    'Self Improvement',
  ],
  'Entertainment': [
    'Movies',
    'TV Shows',
    'Anime',
    'Gaming',
    'Music',
    'Books',
  ],
  'Learning': [
    'Science',
    'Psychology',
    'Philosophy',
    'History',
    'Technology',
  ],
  'Social': [
    'Relationships',
    'Friendship',
    'Mental Wellness',
    'Productivity',
    'Career Advice',
  ],
};

const List<String> kLookingForTags = [
  'Deep Conversation',
  'Just Vibing',
  'Advice',
  'Rant to Someone',
  'Study Buddy',
  'Accountability Partner',
  'Make Friends',
  'Fresh Perspective',
];

const List<String> kReportCategories = [
  'Sexual Content',
  'Harassment',
  'Spam',
  'Hate Speech',
  'Underage User',
  'Other',
];

// ─── Timings ──────────────────────────────────────────────────────────────────
const Duration kReconnectTimeout = Duration(seconds: 60);
const Duration kSessionDeleteDelay = Duration(minutes: 5);
