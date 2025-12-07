enum AppRoutes {
  splash('/'),
  home('/home'),
  homepage('/homepage'),
  search('/search'),
  settings('/settings'),
  camera('/camera'),
  createPetProfile('/create_pet_profile'),
  createPetProfileStep2('/create_pet_profile_step_2');

  const AppRoutes(this.path);
  final String path;

  @override
  String toString() => path;
}
