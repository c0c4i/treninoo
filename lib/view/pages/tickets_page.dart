import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:syncfusion_flutter_core/theme.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:treninoo/utils/ticket_pdf.dart';
import 'package:treninoo/view/components/appbar.dart';
import 'package:treninoo/view/components/buttons/action_button.dart';
import 'package:treninoo/view/components/toast.dart';
import 'package:treninoo/view/style/app_colors.dart';
import 'package:treninoo/view/style/theme.dart';
import 'package:treninoo/view/style/typography.dart';

/// The ticket PDFs of a purchase: one tab each, shared all together.
class TicketsPage extends StatefulWidget {
  const TicketsPage({super.key, required this.pdfs});

  final List<Uint8List> pdfs;

  static Route route(List<Uint8List> pdfs) {
    return MaterialPageRoute<void>(
      builder: (_) => TicketsPage(pdfs: pdfs),
    );
  }

  @override
  State<TicketsPage> createState() => _TicketsPageState();
}

class _TicketsPageState extends State<TicketsPage> {
  int _index = 0;

  Future<void> _share(BuildContext button) async {
    final box = button.findRenderObject() as RenderBox;
    try {
      await TicketPdf.share(
        widget.pdfs,
        box.localToGlobal(Offset.zero) & box.size,
      );
    } catch (e, s) {
      FirebaseCrashlytics.instance.recordError(
        e,
        s,
        reason: 'TicketsPage: share failed',
      );
      if (mounted) {
        TreninooToast.error(context, 'Impossibile condividere i biglietti');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final count = widget.pdfs.length;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: kPadding),
          child: Column(
            children: [
              BeautifulAppBar(
                title: count == 1 ? 'Il tuo biglietto' : 'I tuoi biglietti',
              ),
              if (count > 1) ...[
                SizedBox(height: kPadding),
                DefaultTabController(
                  length: count,
                  child: TabBar(
                    isScrollable: count > 3,
                    indicator: BoxDecoration(
                      borderRadius: BorderRadius.circular(kRadius),
                      color: context.colors.brandTint,
                    ),
                    overlayColor: WidgetStateProperty.all(Colors.transparent),
                    labelColor: context.colors.brandText,
                    unselectedLabelColor:
                        Theme.of(context).colorScheme.onSurface,
                    onTap: (index) => setState(() => _index = index),
                    tabs: [
                      for (var i = 1; i <= count; i++)
                        Tab(
                          child: Text(
                            'Biglietto $i',
                            style: Typo.bodyHeavy,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
              SizedBox(height: kPadding),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(kRadius),
                    border: Border.all(
                      color: Theme.of(context).dividerColor,
                      width: 1,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(kRadius),
                    child: SfPdfViewerTheme(
                      data: SfPdfViewerThemeData(
                        backgroundColor: Theme.of(context).colorScheme.surface,
                        progressBarColor: Theme.of(context).colorScheme.primary,
                      ),
                      // Not a TabBarView: its swipe would fight with moving
                      // around a zoomed ticket.
                      child: IndexedStack(
                        index: _index,
                        sizing: StackFit.expand,
                        children: [
                          for (final pdf in widget.pdfs)
                            SfPdfViewer.memory(pdf),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              SizedBox(height: kPadding),
              Builder(
                builder: (button) => ActionButton(
                  title: 'Salva o condividi',
                  onPressed: () => _share(button),
                ),
              ),
              SizedBox(height: kPadding),
            ],
          ),
        ),
      ),
    );
  }
}
