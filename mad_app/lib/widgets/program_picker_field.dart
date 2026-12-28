import 'package:flutter/material.dart';

import '../ui/pp.dart';
import '../utils/university_programs.dart';

/// A department/program field that supports both selecting from the
/// categorized university programs dropdown AND typing a custom program.
class ProgramPickerField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;

  const ProgramPickerField({
    super.key,
    required this.controller,
    this.label = 'Program / Department',
    this.hint = 'Select or type your program (e.g. BS Computer Science)',
  });

  void _openProgramPicker(BuildContext context) {
    showPpSheet<void>(context, (ctx) {
      final current = controller.text.trim();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          sheetTitle('Select Program / Department'),
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              'Pick a program below or close this sheet to type your own.',
              style: Pp.t(13, c: Pp.muted),
            ),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.55,
            ),
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final group in UniversityPrograms.groups) ...[
                    Padding(
                      padding: const EdgeInsets.only(top: 10, bottom: 4),
                      child: Text(
                        group.category.toUpperCase(),
                        style: Pp.t(11.5, w: FontWeight.w700, c: Pp.blue),
                      ),
                    ),
                    for (final prog in group.programs)
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: () {
                          controller.text = prog;
                          Navigator.pop(ctx);
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
                          child: Row(
                            children: [
                              Expanded(child: Text(prog, style: Pp.t(15))),
                              if (current == prog)
                                const Icon(Icons.check_rounded, color: Pp.blue),
                            ],
                          ),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
        ],
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Pp.t(13.5, w: FontWeight.w600, c: Pp.muted)),
          const SizedBox(height: 6),
          Container(
            height: 52,
            padding: const EdgeInsets.only(left: 16, right: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Pp.line),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: controller,
                    style: Pp.t(15),
                    cursorColor: Pp.blue,
                    decoration: InputDecoration(
                      isCollapsed: true,
                      border: InputBorder.none,
                      hintText: hint,
                      hintStyle: Pp.t(14, c: Pp.muted),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Browse university programs',
                  onPressed: () => _openProgramPicker(context),
                  icon: const Icon(
                    Icons.arrow_drop_down_circle_outlined,
                    color: Pp.blue,
                    size: 22,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
