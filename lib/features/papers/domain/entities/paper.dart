enum PaperNumber { paper1, paper2, paper3, practical }

PaperNumber paperNumberFromDb(String value) {
  switch (value) {
    case 'paper_2':
      return PaperNumber.paper2;
    case 'paper_3':
      return PaperNumber.paper3;
    case 'practical':
      return PaperNumber.practical;
    default:
      return PaperNumber.paper1;
  }
}

String paperNumberLabel(PaperNumber n) {
  switch (n) {
    case PaperNumber.paper1:
      return 'Paper 1';
    case PaperNumber.paper2:
      return 'Paper 2';
    case PaperNumber.paper3:
      return 'Paper 3';
    case PaperNumber.practical:
      return 'Practical';
  }
}

class Paper {
  final String id;
  final String subjectId;
  final int year;
  final PaperNumber paperNumber;
  final String title;
  final String filePath; // Storage object path — not a public URL
  final String? topic;
  final bool isDemo;

  /// Non-null only once fetched via `getPaperDetail`, which joins the
  /// linked answer/solution rows.
  final String? answerFilePath;
  final String? solutionFilePath;
  final String? solutionContent;

  const Paper({
    required this.id,
    required this.subjectId,
    required this.year,
    required this.paperNumber,
    required this.title,
    required this.filePath,
    this.topic,
    required this.isDemo,
    this.answerFilePath,
    this.solutionFilePath,
    this.solutionContent,
  });
}
