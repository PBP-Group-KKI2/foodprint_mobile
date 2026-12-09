class UserProfile {
  UserProfile({
    required this.username,
    required this.roleLabel,
    required this.email,
    required this.points,
    required this.rankLabel,
    required this.showRank,
    this.showEmail = true,
  });

  final String username;
  final String roleLabel;
  String email; 
  final int points;
  final String rankLabel;
  bool showRank;
  bool showEmail;

  bool get isVisitor => roleLabel.toLowerCase().contains('visitor') || username.isEmpty;
  bool get isCitizen => roleLabel.toUpperCase().contains('CITIZEN') || roleLabel.toUpperCase().contains('USER');
  bool get isOrganization => roleLabel.toUpperCase().contains('ORGANIZATION');
  bool get isOfficial => roleLabel.toUpperCase().contains('OFFICIAL');
  bool get isAdmin => roleLabel.toUpperCase().contains('ADMIN') || roleLabel.toLowerCase().contains('staff');

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        username: json['username'] as String? ?? 'Guest',
        roleLabel: json['role_label'] as String? ?? 'Visitor',
        email: json['email'] as String? ?? '',
        points: json['points'] as int? ?? 0,
        rankLabel: json['rank_label'] as String? ?? '-',
        showRank: json['show_rank'] as bool? ?? true,
        showEmail: json['show_email'] as bool? ?? true,
      );

  Map<String, dynamic> toJson() => {
        'username': username,
        'role_label': roleLabel,
        'email': email,
        'points': points,
        'rank_label': rankLabel,
        'show_rank': showRank,
        'show_email': showEmail,
      };
}

