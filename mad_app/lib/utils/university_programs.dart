/// Categorized university programs / departments for student and mentor profiles.
class UniversityProgramGroup {
  final String category;
  final List<String> programs;

  const UniversityProgramGroup(this.category, this.programs);
}

class UniversityPrograms {
  UniversityPrograms._();

  static const List<UniversityProgramGroup> groups = [
    UniversityProgramGroup(
      'Computing & Information Technology',
      [
        'BS Computer Science',
        'BS Software Engineering',
      ],
    ),
    UniversityProgramGroup(
      'Engineering',
      [
        'BS Civil Engineering',
        'BS Computer Engineering',
        'BS Electrical Engineering',
        'BS Mechanical Engineering',
      ],
    ),
    UniversityProgramGroup(
      'Biosciences & Agriculture',
      [
        'BS Agriculture',
        'BS Biochemistry',
        'BS Bioinformatics',
        'BS Biosciences',
        'BS Biotechnology',
        'BS Human Nutrition and Dietetics',
      ],
    ),
    UniversityProgramGroup(
      'Management Sciences',
      [
        'BS Accounting and Finance',
        'BS Business Administration',
      ],
    ),
    UniversityProgramGroup(
      'Sciences & Humanities',
      [
        'BS English',
        'BS Mathematics',
        'BS Mathematics with Data Science',
      ],
    ),
  ];

  static List<String> get all => [
        for (final g in groups) ...g.programs,
      ];

  static const String defaultProgram = 'BS Computer Science';
}
