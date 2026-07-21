String formatTime(int totalSeconds) {
  final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
  final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
  return '$minutes:$seconds';
}

String formatMinutes(int totalSeconds) {
  final minutes = totalSeconds ~/ 60;
  return '$minutes min';
}
