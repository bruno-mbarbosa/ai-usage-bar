class ProcessOutput {
  const ProcessOutput({
    required this.exitCode,
    required this.stdout,
    required this.stderr,
  });

  final int exitCode;

  final String stdout;

  final String stderr;

  @override
  String toString() =>
      'ProcessOutput(exitCode: $exitCode, stdout: <${stdout.length} chars>, '
      'stderr: <${stderr.length} chars>)';
}

abstract interface class ProcessRunner {
  Future<ProcessOutput> run(String executable, List<String> arguments);
}
