// Formatting and banding for the classifier's confidence score.
// Displayed percentage, kept faithful to the model: a score of 0.9998 shows
// as 99.9%, never rounded up to a 100% the classifier cannot back up.
// In plain words: turns the model score into the percentage and the High,
// Medium or Low wording the farmer sees.
String confidencePercent(double confidence) {
  final percent = (confidence * 100).clamp(0.1, 99.9);
  return percent >= 99
      ? '${percent.toStringAsFixed(1)}%'
      : '${percent.round()}%';
}

// How much weight to give a classifier result, from its calibrated score;
// a low result makes the scan detail screen ask the user to retake.
enum ConfidenceLevel { high, medium, low }

// Thresholds are on calibrated probabilities (see docs/calibration.md).
// In plain words: 85 percent and above reads as High, 65 to 85 as Medium,
// and anything lower as Low, where the app asks for a new photo.
ConfidenceLevel confidenceLevel(double confidence) {
  if (confidence >= 0.85) return ConfidenceLevel.high;
  if (confidence >= 0.65) return ConfidenceLevel.medium;
  return ConfidenceLevel.low;
}

String confidenceWord(double confidence) => switch (confidenceLevel(
  confidence,
)) {
  ConfidenceLevel.high => 'High confidence',
  ConfidenceLevel.medium => 'Medium confidence',
  ConfidenceLevel.low => 'Low confidence',
};
