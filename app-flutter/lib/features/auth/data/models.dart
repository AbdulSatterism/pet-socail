typedef Json = Map<String, dynamic>;

/// The names match the API.
enum Species {
  cat('CAT', '🐱'),
  dog('DOG', '🐶'),
  bird('BIRD', '🦜'),
  rabbit('RABBIT', '🐰'),
  other('OTHER', '🐾');

  const Species(this.code, this.emoji);

  final String code;
  final String emoji;
}

enum PetGender {
  male('MALE'),
  female('FEMALE'),
  unknown('UNKNOWN');

  const PetGender(this.code);

  final String code;
}

class Place {
  const Place({required this.id, required this.name, this.areas = const []});

  factory Place.fromJson(Json json) => Place(
    id: json['id'] as int,
    name: json['name'] as String,
    areas: [
      for (final area in json['areas'] as List? ?? const []) Place.fromJson(area as Json),
    ],
  );

  final int id;
  final String name;

  /// Empty for an area, and for a city without areas.
  final List<Place> areas;
}

/// A pet or page of the logged-in owner.
class OwnProfile {
  const OwnProfile({
    required this.id,
    required this.isPage,
    required this.handle,
    required this.name,
    this.avatarUrl,
    this.bio,
    this.species,
    this.breed,
    this.gender,
    this.birthDate,
    this.traits = const [],
    this.category,
    this.isPrivate = false,
    this.messagePolicy = 'EVERYONE',
    this.hidden = false,
  });

  factory OwnProfile.fromJson(Json json) => OwnProfile(
    id: json['id'] as String,
    isPage: json['kind'] == 'PAGE',
    handle: json['handle'] as String,
    name: json['name'] as String,
    avatarUrl: json['avatarUrl'] as String?,
    bio: json['bio'] as String?,
    species: json['species'] as String?,
    breed: json['breed'] as String?,
    gender: json['gender'] as String?,
    birthDate: json['birthDate'] as String?,
    traits: [...?(json['traits'] as List?)?.cast<String>()],
    category: json['pageCategory'] as String?,
    isPrivate: json['isPrivate'] as bool? ?? false,
    messagePolicy: json['messagePolicy'] as String? ?? 'EVERYONE',
    hidden: json['hidden'] as bool? ?? false,
  );

  final String id;
  final bool isPage;
  final String handle;
  final String name;
  final String? avatarUrl;
  final String? bio;
  final String? species;
  final String? breed;
  final String? gender;

  /// Year, month and day, as the API sends it.
  final String? birthDate;
  final List<String> traits;
  final String? category;
  final bool isPrivate;

  /// `EVERYONE`, `FRIENDS` or `NOBODY`.
  final String messagePolicy;

  /// Hidden by a moderator.
  final bool hidden;
}

enum SetupStep {
  owner('OWNER_PROFILE'),
  pet('PET_PROFILE'),
  done('DONE');

  const SetupStep(this.code);

  final String code;
}

/// The logged-in owner.
class Me {
  const Me({
    required this.email,
    required this.nextStep,
    this.fullName,
    this.avatarUrl,
    this.bio,
    this.city,
    this.area,
    this.activeProfileId,
    this.profiles = const [],
    this.hasPassword = true,
    this.deleteAfter,
  });

  factory Me.fromJson(Json json) {
    Place? place(String key) =>
        json[key] == null ? null : Place.fromJson(json[key] as Json);
    return Me(
      email: json['email'] as String,
      nextStep: SetupStep.values.firstWhere((s) => s.code == json['nextStep']),
      fullName: json['fullName'] as String?,
      avatarUrl: json['avatarUrl'] as String?,
      bio: json['bio'] as String?,
      city: place('city'),
      area: place('area'),
      activeProfileId: json['activeProfileId'] as String?,
      profiles: [
        for (final profile in json['profiles'] as List) OwnProfile.fromJson(profile as Json),
      ],
      hasPassword: json['hasPassword'] as bool? ?? true,
      deleteAfter: DateTime.tryParse(json['deleteAfter'] as String? ?? ''),
    );
  }

  final String email;
  final SetupStep nextStep;
  final String? fullName;
  final String? avatarUrl;
  final String? bio;
  final Place? city;
  final Place? area;
  final String? activeProfileId;
  final List<OwnProfile> profiles;
  final bool hasPassword;

  /// Set while the account waits for deletion.
  final DateTime? deleteAfter;

  /// The profile that acts. Everything social is done as this one.
  OwnProfile? get active =>
      profiles.where((p) => p.id == activeProfileId).firstOrNull ?? profiles.firstOrNull;
}

/// The names match the API.
enum PageCategory {
  petShop('PET_SHOP'),
  foodSeller('FOOD_SELLER'),
  vetClinic('VET_CLINIC'),
  shelter('SHELTER'),
  groomer('GROOMER'),
  trainer('TRAINER'),
  other('OTHER');

  const PageCategory(this.code);

  final String code;
}

enum CodeFlow { signUp, reset }

/// An unfinished sign-up or password reset. It is saved, so the app can close halfway.
class AuthDraft {
  const AuthDraft({
    required this.flow,
    required this.email,
    required this.resendAt,
    required this.startedAt,
    this.token,
  });

  factory AuthDraft.fromJson(Json json) => AuthDraft(
    flow: CodeFlow.values.byName(json['flow'] as String),
    email: json['email'] as String,
    resendAt: DateTime.parse(json['resendAt'] as String),
    startedAt: DateTime.parse(json['startedAt'] as String),
    token: json['token'] as String?,
  );

  final CodeFlow flow;
  final String email;
  final DateTime resendAt;
  final DateTime startedAt;

  /// Proof of a correct code. Null until then.
  final String? token;

  AuthDraft withToken(String token) => AuthDraft(
    flow: flow,
    email: email,
    resendAt: resendAt,
    startedAt: startedAt,
    token: token,
  );

  Json toJson() => {
    'flow': flow.name,
    'email': email,
    'resendAt': resendAt.toIso8601String(),
    'startedAt': startedAt.toIso8601String(),
    'token': token,
  };
}
