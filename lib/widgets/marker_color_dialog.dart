import 'package:flutter/material.dart';

class MarkerColorDialog extends StatefulWidget {
  final String title;
  final Color initialColor;

  const MarkerColorDialog({
    super.key,
    required this.title,
    required this.initialColor,
  });

  @override
  State<MarkerColorDialog> createState() => _MarkerColorDialogState();
}

class _MarkerColorDialogState extends State<MarkerColorDialog> {
  static const List<int> _presets = [
    0xFF000000, 0xFF424242, 0xFF696969, 0xFFA9A9A9, 0xFFDCDCDC, 0xFFFFFFFF,
    0xFF9ACD32, 0xFF008000, 0xFF00FF7F, 0xFF00CED1, 0xFF0000FF, 0xFF1E90FF,
    0xFF4FC3F7, 0xFF00BFFF, 0xFF800080, 0xFFEE82EE, 0xFFFF0000, 0xFFFF4500,
    0xFFFFA500, 0xFFFFD700, 0xFF8B4513, 0xFFFF69B4,
  ];

  late Color _color;
  late final TextEditingController _controller;

  String get _hex => _color.toARGB32()
      .toRadixString(16)
      .padLeft(8, '0')
      .substring(2)
      .toUpperCase();

  @override
  void initState() {
    super.initState();
    _color = widget.initialColor;
    _controller = TextEditingController(text: _hex);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _applyControllerText() {
    final text = _controller.text.trim().replaceAll('#', '');
    final value = int.tryParse('FF$text', radix: 16);
    if (text.length == 6 && value != null) {
      setState(() {
        _color = Color(value);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final value in _presets)
                InkWell(
                  onTap: () => setState(() {
                    _color = Color(value);
                    _controller.text = _hex;
                  }),
                  child: Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: Color(value),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _color.toARGB32() == value
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).dividerColor,
                        width: _color.toARGB32() == value ? 3 : 1,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text('#', style: Theme.of(context).textTheme.bodyLarge),
              const SizedBox(width: 4),
              Expanded(
                child: TextField(
                  controller: _controller,
                  maxLength: 6,
                  onSubmitted: (_) => _applyControllerText(),
                  decoration: const InputDecoration(
                    labelText: 'Код цвета (например 9ACD32)',
                    counterText: '',
                    border: OutlineInputBorder(),
                  ),
                  style: TextStyle(
                    fontFamily: 'monospace',
                    color: _color,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Текущий цвет: #$_hex',
            style: TextStyle(color: _color, fontWeight: FontWeight.bold),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Отмена'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_color),
          child: const Text('Применить'),
        ),
      ],
    );
  }
}
