class User {
  int? id;
  String fullName;
  String email;
  String password;
  int status;
  String avatarUrl;
  String jobTitle;
  String department;
  String bio;
  String phoneNumber;

  static const String tableName = 'users';
  static const String colId = 'id';
  static const String colFullName = 'full_name';
  static const String colEmail = 'email';
  static const String colPassword = 'password';
  static const String colStatus = 'status';
  static const String colAvatarUrl = 'avatar_url';
  static const String colJobTitle = 'job_title';
  static const String colDepartment = 'department';
  static const String colBio = 'bio';
  static const String colPhoneNumber = 'phone_number';

  User({
    this.id,
    required this.fullName,
    required this.email,
    required this.password,
    this.status = 0,
    this.avatarUrl = '',
    this.jobTitle = 'Team Member',
    this.department = 'Engineering',
    this.bio = 'Collaborating on Executive Workspace Pro',
    this.phoneNumber = '',
  });

  Map<String, dynamic> toMap() {
    return {
      colId: id,
      colFullName: fullName,
      colEmail: email,
      colPassword: password,
      colStatus: status,
      colAvatarUrl: avatarUrl,
      colJobTitle: jobTitle,
      colDepartment: department,
      colBio: bio,
      colPhoneNumber: phoneNumber,
    };
  }

  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map[colId] is int ? map[colId] : int.tryParse(map[colId]?.toString() ?? ''),
      fullName: map['fullname'] ?? map[colFullName] ?? '',
      email: map['email'] ?? map[colEmail] ?? '',
      password: map['password'] ?? map[colPassword] ?? '',
      status: map['status'] ?? map[colStatus] ?? 0,
      avatarUrl: map['avatar_url'] ?? map[colAvatarUrl] ?? '',
      jobTitle: map['job_title'] ?? map[colJobTitle] ?? 'Team Member',
      department: map['department'] ?? map[colDepartment] ?? 'Engineering',
      bio: map['bio'] ?? map[colBio] ?? 'Collaborating on Executive Workspace Pro',
      phoneNumber: map['phone_number'] ?? map[colPhoneNumber] ?? '',
    );
  }
}