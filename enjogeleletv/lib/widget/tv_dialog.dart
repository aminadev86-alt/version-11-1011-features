import 'tv_focus_highlight.dart';
import 'package:enjogerere/widget/tv_action_button.dart';
import 'package:enjogerere/widget/tv_glass_surface.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

/// A bounded, scrollable modal with standard directional traversal and Back.
class TvDialogShell extends StatelessWidget {
  final Widget? title, content;
  final List<Widget>? children, actions;
  const TvDialogShell(
      {super.key, this.title, this.content, this.children, this.actions});
  @override
  Widget build(BuildContext context) => Theme(
      data: ThemeData.dark().copyWith(
          textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme),
          textButtonTheme:TextButtonThemeData(style:tvRemoteButtonStyle()),
          elevatedButtonTheme:ElevatedButtonThemeData(style:tvRemoteButtonStyle()),
          focusColor: const Color(0x4400ffff)),
      child: Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: EdgeInsets.symmetric(
            horizontal: MediaQuery.sizeOf(context).width * .08, vertical: 24),
        child: ConstrainedBox(
          constraints: BoxConstraints(
              maxWidth: 520,
              maxHeight: MediaQuery.sizeOf(context).height * .88),
          child: FocusTraversalGroup(
            policy: ReadingOrderTraversalPolicy(),
            child: Shortcuts(
                shortcuts: const {
                  SingleActivator(LogicalKeyboardKey.escape,includeRepeats:false): DismissIntent(),
                  SingleActivator(LogicalKeyboardKey.goBack,includeRepeats:false): DismissIntent(),
                },
                child: Actions(
                    actions: {
                      DismissIntent:
                          CallbackAction<DismissIntent>(onInvoke: (_) {
                        Navigator.maybePop(context);
                        return null;
                      })
                    },
                    child: Focus(canRequestFocus: false,
                      onKeyEvent: (_, event) => event is KeyRepeatEvent &&
                        (event.logicalKey == LogicalKeyboardKey.select ||
                         event.logicalKey == LogicalKeyboardKey.enter ||
                         event.logicalKey == LogicalKeyboardKey.numpadEnter ||
                         event.logicalKey == LogicalKeyboardKey.space ||
                         event.logicalKey == LogicalKeyboardKey.goBack ||
                         event.logicalKey == LogicalKeyboardKey.escape)
                          ? KeyEventResult.handled : KeyEventResult.ignored,
                      child: TvGlassSurface(
                      frosted: true,
                      padding: const EdgeInsets.all(20),
                      child: DefaultTextStyle(
                        style: GoogleFonts.inter(
                            color: Colors.white, fontSize: 14),
                        child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (title != null) ...[
                                DefaultTextStyle.merge(
                                    style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800),
                                    child: title!),
                                const SizedBox(height: 16)
                              ],
                              Flexible(
                                  child: SingleChildScrollView(
                                      child: content ??
                                          Column(
                                              mainAxisSize: MainAxisSize.min,
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.stretch,
                                              children: children ?? const []))),
                              if (actions != null) ...[
                                const SizedBox(height: 16),
                                Wrap(
                                    alignment: WrapAlignment.end,
                                    spacing: 12,
                                    runSpacing: 8,
                                    children: actions!)
                              ],
                            ]),
                      ),
                    )))),
          ),
        ),
      ));
}

class TvChoice<T> {
  final String label;
  final T value;
  final bool selected;
  const TvChoice(this.label, this.value, {this.selected = false});
}

Future<T?> showTvChoices<T>(BuildContext context,
    {required String title, required List<TvChoice<T>> options}) async {
  final previous = FocusManager.instance.primaryFocus;
  try {
    return await showDialog<T>(
        context: context,
        builder: (dialogContext) => TvDialogShell(
              title: Text(title,
                  style: GoogleFonts.inter(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Colors.white)),
              children: [
                for (int i = 0; i < options.length; i++)
                  Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: TvActionButton(
                          label: options[i].label,
                          selected: options[i].selected,
                          autofocus: options[i].selected ||
                              (i == 0 && !options.any((o) => o.selected)),
                          icon:
                              options[i].selected ? Icons.check_rounded : null,
                          onPressed: () =>
                              Navigator.pop(dialogContext, options[i].value)))
              ],
              actions: [
                TvActionButton(
                    label: 'Close',
                    autofocus: options.isEmpty,
                    onPressed: () => Navigator.pop(dialogContext))
              ],
            ));
  } finally {
    final previousContext=previous?.context;
    if (previousContext!=null&&previousContext.mounted&&previous!.canRequestFocus&&ModalRoute.of(previousContext)?.isCurrent!=false) previous.requestFocus();
  }
}
