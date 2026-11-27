import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:yhwh/controllers/HighlighterPageController.dart';
import 'package:lazy_load_scrollview/lazy_load_scrollview.dart';
import 'package:yhwh/pages/HighlighterViewerPage.dart';
import 'package:yhwh/widgets/CardVerseHightlight.dart';

class HighlighterPage extends StatelessWidget {
  final bool isTab;

  const HighlighterPage({Key? key, this.isTab = false}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).canvasColor,
      appBar: AppBar(
        scrolledUnderElevation: 0,
        automaticallyImplyLeading: false,
        title: Text('Resaltados',
          style: Theme.of(context).textTheme.bodyLarge!.copyWith(
            fontSize: 21,
            fontWeight: FontWeight.bold,
            color: Theme.of(context).indicatorColor
          )
        ),
        backgroundColor: Theme.of(context).canvasColor,
        elevation: 0,
        
        leading: isTab
            ? null
            : IconButton(
                tooltip: 'Volver',
                icon: Icon(Icons.arrow_back, color: Theme.of(context).indicatorColor),
                onPressed: Get.back,
              ),

        bottom: PreferredSize(
          child: Container(
            color: Theme.of(context).indicatorColor.withValues(alpha: 0.8),
            height: 1.5
          ),
          
          preferredSize: Size.fromHeight(0)
        ),
      ),

      // floatingActionButton: GetBuilder<HighlighterPageController>(
      //   init: HighlighterPageController(),
      //   builder: (highlighterPageController) => Column(
      //     mainAxisSize: MainAxisSize.min,
      //     children: [
      //       MaterialButton(
      //         height: 57,
      //         elevation: 8,
      //         color: Theme.of(context).floatingActionButtonTheme.backgroundColor,
      //         child: Icon(Icons.delete, color: Theme.of(context).textTheme.bodyLarge!.color),
      //         shape: CircleBorder(),
      //         onPressed: highlighterPageController.clearList
      //       ),
      //     ],
      //   )
      // ),

      body: GetBuilder<HighlighterPageController>(
        init: HighlighterPageController(),
        builder: (highlighterPageController) => LazyLoadScrollView(
          onEndOfPage: highlighterPageController.lazyAddMoreData,
          child: Padding(
            padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewPadding.bottom),
            child: RawScrollbar(
              radius: Radius.circular(30),
              thumbColor: Theme.of(context).indicatorColor.withValues(alpha: 0.4),
              child: ListView.separated(
                itemCount: highlighterPageController.data.length,
                padding: const EdgeInsets.only(bottom: 95),
                
                separatorBuilder: (context, index) => Divider(
                  color: Theme.of(context).indicatorColor,
                  height: 0,
                  thickness: 0,
                  indent: 12,
                  endIndent: 12,
                ),
                
                itemBuilder: (context, index){
                  return CardVerseHightlight(
                    key: ValueKey(highlighterPageController.data[index].id),
                    highlighterItem: highlighterPageController.data[index],
                    onTap: (){
                      Get.to(()=> HighlighterViewerPage(), arguments: highlighterPageController.data[index]);
                    },
                  );
                }
              ),
            ),
          ),
        ),
      ),
    );
  }
}