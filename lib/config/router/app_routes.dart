enum AppRoutes {
  splash('/'),
  home('/home'),
  tasksScreen('/tasks_screen'),
  search('/search'),
  settings('/settings'),
  camera('/camera'),
  createPetProfile('/create_pet_profile'),
  createPetProfileStep2('/create_pet_profile_step_2'),
  createPetProfileStep3('/create_pet_profile_step_3'),
  createPetProfileStep4('/create_pet_profile_step_4'),
  createPetProfileStep5('/create-pet-profile/step-5'),
  createPetProfileStep6('/create-pet-profile/step-6'),
  createPetProfileStep7('/create-pet-profile/step-7'),
  welcome('/welcome'),
  health('/health'),
  logPetWeight('/log-pet-weight'),
  communityFeed('/community-feed'),
  createPost('/create-post'),
  comments('/comments'),
  login('/login');

  const AppRoutes(this.path);
  final String path;

  @override
  String toString() => path;
}
