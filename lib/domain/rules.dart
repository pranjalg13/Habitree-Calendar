/// Growth stages, smallest first.
enum Stage { seed, sprout, seedling, sapling, youngTree, matureTree }

/// Every number behind growth and shields. Change them here and nowhere else.
class Rules {
  const Rules({
    this.matureAt = 365,
    this.sproutAt = 1,
    this.seedlingAt = 15,
    this.saplingAt = 60,
    this.youngTreeAt = 150,
    this.shieldDays = 20,
    this.maxShields = 3,
  });

  static const Rules standard = Rules();

  /// Growth points for a mature tree. Points stop here.
  final int matureAt;
  final int sproutAt;
  final int seedlingAt;
  final int saplingAt;
  final int youngTreeAt;

  /// Complete days in a calendar month that earn a shield.
  final int shieldDays;
  final int maxShields;

  Stage stageFor(int points) => switch (points) {
    _ when points >= matureAt => Stage.matureTree,
    _ when points >= youngTreeAt => Stage.youngTree,
    _ when points >= saplingAt => Stage.sapling,
    _ when points >= seedlingAt => Stage.seedling,
    _ when points >= sproutAt => Stage.sprout,
    _ => Stage.seed,
  };

  int startOf(Stage stage) => switch (stage) {
    Stage.seed => 0,
    Stage.sprout => sproutAt,
    Stage.seedling => seedlingAt,
    Stage.sapling => saplingAt,
    Stage.youngTree => youngTreeAt,
    Stage.matureTree => matureAt,
  };
}
