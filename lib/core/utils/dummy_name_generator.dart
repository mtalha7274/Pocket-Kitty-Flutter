import 'dart:math';

class DummyNameGenerator {
  static const List<String> _adjectives = [
    'Fluffy',
    'Happy',
    'Sleepy',
    'Cuddly',
    'Fuzzy',
    'Bouncy',
    'Lazy',
    'Grumpy',
    'Tiny',
    'Silly',
    'Mighty',
    'Gentle',
    'Brave',
    'Sneaky',
    'Cheerful',
  ];

  static const List<String> _nouns = [
    'Paws',
    'Whiskers',
    'Tail',
    'Pup',
    'Kitten',
    'Bunny',
    'Hamster',
    'Parrot',
    'Ferret',
    'Goldfish',
    'Puppy',
    'Kitty',
    'Doggo',
    'Birdie',
    'Gecko',
  ];

  static String generate() {
    final random = Random();
    final adj = _adjectives[random.nextInt(_adjectives.length)];
    final noun = _nouns[random.nextInt(_nouns.length)];
    final number = 1000 + random.nextInt(9000);
    return '$adj $noun #$number';
  }
}
