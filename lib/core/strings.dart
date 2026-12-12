// Interface words in the three languages.
const Map<String, Map<String, String>> _s = {
  'tryAgain': {'ms': 'Cuba lagi!', 'en': 'Try again!', 'zh': '再试一次!'},
  'next': {'ms': 'Seterusnya', 'en': 'Next', 'zh': '下一个'},
  'start': {'ms': 'Jom mula!', 'en': "Let's go!", 'zh': '出发吧!'},
  'locked': {
    'ms': 'Kumpul {n} bintang lagi untuk buka tempat ini!',
    'en': 'Collect {n} more stars to open this place!',
    'zh': '再收集{n}颗星星就能打开这里!',
  },
  'newPlace': {'ms': 'Tempat baru dibuka!', 'en': 'New place unlocked!', 'zh': '新地方开放了!'},
  'wellDone': {'ms': 'Syabas!', 'en': 'Well done!', 'zh': '做得好!'},
  'goodTry': {'ms': 'Bagus!', 'en': 'Good job!', 'zh': '很好!'},
  'playFor3': {'ms': 'Main lagi untuk 3 bintang', 'en': 'Play again for 3 stars', 'zh': '再玩一次拿3颗星'},
  'soundGroup': {'ms': 'Bunyi & suara', 'en': 'Sound & voice', 'zh': '声音'},
  'playGroup': {'ms': 'Permainan', 'en': 'Play', 'zh': '游戏'},
  'playAgain': {'ms': 'Main lagi', 'en': 'Play again', 'zh': '再玩一次'},
  'backpack': {'ms': 'Beg Ajaib Raef', 'en': "Raef's Magic Backpack", 'zh': 'Raef的魔法书包'},
  'backpackHint': {
    'ms': 'Dapatkan bintang untuk kumpul pelekat!',
    'en': 'Earn stars to collect stickers!',
    'zh': '获得星星来收集贴纸!',
  },
  'settings': {'ms': 'Tetapan Ibu Bapa', 'en': 'Parent Settings', 'zh': '家长设置'},
  'holdToOpen': {'ms': 'Tekan dan tahan untuk buka', 'en': 'Press and hold to open', 'zh': '长按打开'},
  'music': {'ms': 'Muzik latar', 'en': 'Background music', 'zh': '背景音乐'},
  'sfx': {'ms': 'Bunyi', 'en': 'Sound effects', 'zh': '音效'},
  'voice': {'ms': 'Suara (baca soalan)', 'en': 'Voice (reads questions)', 'zh': '语音(朗读题目)'},
  'speechRate': {'ms': 'Kelajuan suara', 'en': 'Voice speed', 'zh': '语速'},
  'unlockAll': {'ms': 'Buka semua tempat & buku', 'en': 'Unlock all places & books', 'zh': '解锁所有地方和书'},
  'reset': {'ms': 'Padam semua bintang', 'en': 'Reset all stars', 'zh': '清除所有星星'},
  'resetConfirm': {
    'ms': 'Padam semua bintang dan mula semula?',
    'en': 'Delete all stars and start over?',
    'zh': '清除所有星星并重新开始?',
  },
  'cancel': {'ms': 'Batal', 'en': 'Cancel', 'zh': '取消'},
  'yes': {'ms': 'Ya', 'en': 'Yes', 'zh': '是'},
  'language': {'ms': 'Bahasa', 'en': 'Language', 'zh': '语言'},
  'progress': {'ms': 'Kemajuan', 'en': 'Progress', 'zh': '进度'},
  'score': {'ms': 'Markah', 'en': 'Score', 'zh': '分数'},
  'certificate': {'ms': 'SIJIL', 'en': 'CERTIFICATE', 'zh': '证书'},
  'certText': {
    'ms': 'Tahniah! Kamu sudah bersedia untuk tahun pertama tadika!',
    'en': 'Congratulations! You are ready for your first year of kindergarten!',
    'zh': '恭喜!你已经准备好上幼儿园第一年了!',
  },
  'thatIs': {'ms': 'Itu {x}.', 'en': 'That is {x}.', 'zh': '那是{x}。'},
  'intro1': {
    'ms': 'Hai! Saya Raef. Ini beg dinosaur ajaib saya!',
    'en': "Hi! I'm Raef. This is my magic dinosaur backpack!",
    'zh': '你好!我是Raef。这是我的魔法恐龙书包!',
  },
  'intro2': {
    'ms': 'Di dalam beg ini ada peta pengembaraan. Jom kita jelajah kampung, pulau dan seluruh dunia!',
    'en': "Inside is an adventure map. Let's explore the village, the islands and the whole world!",
    'zh': '书包里有一张冒险地图。我们一起去探索村庄、小岛和全世界吧!',
  },
  'intro3': {
    'ms': 'Main permainan, kumpul bintang, dan buka tempat baru. Jom mula!',
    'en': "Play games, collect stars and open new places. Let's go!",
    'zh': '玩游戏、收集星星、打开新地方。出发吧!',
  },
  'mapHello': {'ms': 'Nak ke mana hari ini?', 'en': 'Where shall we go today?', 'zh': '今天我们去哪里?'},
  'appName': {'ms': 'Learn&Play', 'en': 'Learn&Play', 'zh': 'Learn&Play'},
  'continue': {'ms': 'Sambung', 'en': 'Continue', 'zh': '继续'},
  'continueSay': {'ms': 'Jom main {game}!', 'en': "Let's play {game}!", 'zh': '我们来玩{game}!'},
  'quitAsk': {'ms': 'Nak berhenti?', 'en': 'Stop playing?', 'zh': '要停下来吗?'},
  'playOn': {'ms': 'Main lagi', 'en': 'Keep playing', 'zh': '继续玩'},
  'playThis': {'ms': 'Main ini!', 'en': 'Play this!', 'zh': '玩这个!'},
  'homeHello': {'ms': 'Nak main apa hari ini?', 'en': 'What shall we play today?', 'zh': '今天玩什么?'},
  'quickGame': {'ms': 'Quick Game', 'en': 'Quick Game', 'zh': 'Quick Game'},
  'bacaBuku': {'ms': 'Baca Buku', 'en': 'Read a Book', 'zh': '读书'},
  'quickGameSay': {'ms': 'Quick Game! Jom main!', 'en': "Quick Game! Let's play!", 'zh': '小游戏!一起玩吧!'},
  'bacaBukuSay': {'ms': 'Baca Buku! Jom membaca!', 'en': "Let's read a book!", 'zh': '一起读书吧!'},
  'shelfHello': {'ms': 'Pilih satu buku!', 'en': 'Pick a book!', 'zh': '选一本书!'},
  'level': {'ms': 'Tahap {n}', 'en': 'Level {n}', 'zh': '第{n}级'},
  'levelLocked': {
    'ms': 'Habiskan semua buku Tahap {n} dulu! Lagi {m} buku.',
    'en': 'Finish all the Level {n} books first! {m} more to go.',
    'zh': '先读完第{n}级的书!还有{m}本。',
  },
  'levelOpened': {'ms': 'Tahap baru dibuka!', 'en': 'New level unlocked!', 'zh': '新的级别开放了!'},
  'noBooks': {
    'ms': 'Buku dalam bahasa ini akan datang!',
    'en': 'Books in this language are coming soon!',
    'zh': '中文书快来了!',
  },
  'booksRead': {'ms': '{n} buku', 'en': '{n} books', 'zh': '{n}本书'},
  'bookDone': {'ms': 'Hebat! Kamu habis baca buku ini!', 'en': 'Great! You finished this book!', 'zh': '太棒了!你读完了这本书!'},
  'giftReady': {'ms': 'Pilih hadiah!', 'en': 'Pick a gift!', 'zh': '选一个礼物!'},
  'giftBooks': {'ms': 'Lagi {n} buku untuk dapat hadiah!', 'en': '{n} more books to get a gift!', 'zh': '再读{n}本书就有礼物!'},
  'readAgain': {'ms': 'Baca lagi', 'en': 'Read again', 'zh': '再读一次'},
  'question': {'ms': 'Soalan', 'en': 'Question', 'zh': '问题'},
};

const praise = {
  'ms': ['Bagus!', 'Hebat!', 'Pandai!', 'Betul!', 'Syabas!'],
  'en': ['Great!', 'Awesome!', 'Well done!', 'Correct!', 'Super!'],
  'zh': ['真棒!', '对了!', '太好了!', '好厉害!'],
};

String tr(String key, String lang, {Map<String, String> args = const {}}) {
  var v = _s[key]?[lang] ?? _s[key]?['en'] ?? key;
  args.forEach((k, a) => v = v.replaceAll('{$k}', a));
  return v;
}
