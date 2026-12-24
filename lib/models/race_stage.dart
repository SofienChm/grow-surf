/// The places to race in. Chosen on the home menu, or in the friends menu.
///
/// Rooms store the index: add new stages at the end only.
enum RaceStage {
  /// The winding mountain slope.
  slope('STAGE 1', 'Snowy slope', raceLength: 1200),

  /// A mostly straight street with cars, trucks and houses.
  street('STAGE 2', 'Snowy street', raceLength: 1200, unlockedBy: slope),

  /// A long way down from the mountains into the city, with huge jumps.
  city('STAGE 3', 'Snow City', raceLength: 2300, unlockedBy: street),

  /// A valley between volcanoes, with a lava river and a giant snowball.
  /// Only in races with friends.
  volcano('STAGE 4', 'Volcano Valley', raceLength: 2000, friendsOnly: true),

  /// From a city street over two drops and a highway, off a huge cliff into
  /// a valley with a railway crossing. Only in races with friends.
  junction('STAGE 5', 'Frost Junction', raceLength: 2400, friendsOnly: true),

  /// The user's level 9: golden trees, a rock cave, crates, gravestone
  /// steps, a village, an icicle cave and a temple. Only in races with friends.
  shrine('STAGE 6', 'Shrine Canyon', raceLength: 3850, friendsOnly: true);

  const RaceStage(
    this.title,
    this.place, {
    required this.raceLength,
    this.unlockedBy,
    this.friendsOnly = false,
  });

  final String title;
  final String place;

  /// Metres from the start to the finish line.
  final double raceLength;

  /// Closed until one race is won in this stage. Null if always open.
  /// A win there leads straight on to this stage.
  final RaceStage? unlockedBy;

  /// Not on the home menu: no coins, no upgrades, nothing saved.
  final bool friendsOnly;

  /// The stages of the home menu, each with its own saved progress.
  static final List<RaceStage> solo = [
    for (final stage in values)
      if (!stage.friendsOnly) stage,
  ];

  /// The stage that a win here opens, or null for the last one.
  RaceStage? get next {
    for (final stage in solo) {
      if (stage.unlockedBy == this) return stage;
    }
    return null;
  }
}
