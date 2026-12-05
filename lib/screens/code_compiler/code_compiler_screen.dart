import 'package:flutter/material.dart';

class CodeCompilerScreen extends StatelessWidget {
  const CodeCompilerScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Code scratchpad')),
      body: const SafeArea(
        child: Padding(
          padding: EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Online compilation is not available in this build. '
                'Use this as a local scratchpad and run your code in your own IDE.',
              ),
              SizedBox(height: 16),
              Expanded(
                child: TextField(
                  decoration: InputDecoration(
                    labelText: 'Code',
                    alignLabelWithHint: true,
                    border: OutlineInputBorder(),
                  ),
                  style: TextStyle(fontFamily: 'monospace'),
                  maxLines: null,
                  expands: true,
                  textAlignVertical: TextAlignVertical.top,
                  autocorrect: false,
                  enableSuggestions: false,
                ),
              ),
              SizedBox(height: 8),
              Text('StudyHub does not send or save your scratchpad text.'),
            ],
          ),
        ),
      ),
    );
  }
}
