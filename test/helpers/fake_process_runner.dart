import 'package:ai_usage_bar/data/services/process/process_runner.dart';

class FakeProcessRunner implements ProcessRunner {
  FakeProcessRunner({
    this.exitCode = 0,
    this.stdout = '',
    this.stderr = '',
    this.error,
  });

  final int exitCode;
  final String stdout;
  final String stderr;
  final Exception? error;
  final calls = <List<String>>[];

  @override
  Future<ProcessOutput> run(String executable, List<String> arguments) async {
    calls.add([executable, ...arguments]);
    final failure = error;
    if (failure != null) throw failure;
    return ProcessOutput(exitCode: exitCode, stdout: stdout, stderr: stderr);
  }
}
