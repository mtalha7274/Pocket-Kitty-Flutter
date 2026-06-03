class FundraiserModel {
  const FundraiserModel({
    required this.id,
    required this.title,
    required this.petName,
    required this.postedBy,
    required this.description,
    required this.goalAmount,
    required this.raisedAmount,
    required this.donorCount,
    required this.petImages,
    required this.vetProofImage,
    required this.bankName,
    required this.accountTitle,
    required this.accountNumber,
    required this.postedAt,
  });

  final String id;
  final String title;
  final String petName;
  final String postedBy;
  final String description;
  final double goalAmount;
  final double raisedAmount;
  final int donorCount;
  final List<String> petImages;
  final String vetProofImage;
  final String bankName;
  final String accountTitle;
  final String accountNumber;
  final DateTime postedAt;

  double get progress {
    if (goalAmount <= 0) return 0;
    return (raisedAmount / goalAmount).clamp(0.0, 1.0);
  }
}
