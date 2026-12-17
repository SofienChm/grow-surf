/// The places to race in. Chosen on the home menu.
enum RaceStage {
  /// The winding mountain slope.
  slope('STAGE 1', 'Snowy slope', raceLength: 1200),

  /// A mostly straight street with cars, trucks and houses.
  street('STAGE 2', 'Snowy street', raceLength: 1200),

  /// A long way down from the mountains into the city, with huge jumps.
  city('STAGE 3', 'Snow City', raceLength: 2300, unlockedBy: street);

  const RaceStage(
    this.title,
    this.place, {
    required this.raceLength,
    this.unlockedBy,
  });

  final String title;
  final String place;

  /// Metres from the start to the finish line.
  final double raceLength;

  /// Closed until one race is won in this stage. Null if always open.
  final RaceStage? unlockedBy;
}
