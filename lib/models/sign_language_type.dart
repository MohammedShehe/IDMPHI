enum SignLanguageType {
  tsl('Tanzanian Sign Language (TSL)', 'TSL'),
  isl('International Sign Language (ISL)', 'ISL'),
  asl('American Sign Language (ASL)', 'ASL'),
  humanInterpreter('Mkalimani wa Kibinadamu (CHAVITA)', 'HUMAN_TSL'),
  none('No Sign Pinned', 'NONE');

  final String displayName;
  final String code;
  const SignLanguageType(this.displayName, this.code);

  String localizedLabel(bool isSwahili) {
    if (!isSwahili) return displayName;
    return switch (this) {
      SignLanguageType.tsl => 'Lugha ya Alama ya Tanzania (TSL)',
      SignLanguageType.isl => 'Lugha ya Alama ya Kimataifa (IS)',
      SignLanguageType.asl => 'Lugha ya Alama ya Marekani (ASL)',
      SignLanguageType.humanInterpreter => 'Mkalimani wa lugha ya alama',
      SignLanguageType.none => 'Hakuna mkalimani aliyechaguliwa',
    };
  }
}

enum UserRole {
  admin('Administrator'),
  deafUser('Deaf / Hard of Hearing User'),
  interpreter('Sign Language Interpreter (CHAVITA)'),
  host('Meeting Host'),
  participant('Meeting Participant');

  final String label;
  const UserRole(this.label);

  String localizedLabel(bool isSwahili) {
    if (!isSwahili) return label;
    return switch (this) {
      UserRole.admin => 'Msimamizi',
      UserRole.deafUser => 'Mtumiaji kiziwi au mwenye usikivu hafifu',
      UserRole.interpreter => 'Mkalimani wa lugha ya alama',
      UserRole.host => 'Mwenyeji wa mkutano',
      UserRole.participant => 'Mshiriki wa mkutano',
    };
  }
}
