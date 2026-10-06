import 'package:flutter/material.dart';
import 'package:laicai_chat/l10n/S.dart';
import 'package:nim_chatkit/router/imkit_router_constants.dart';
import 'package:netease_common_ui/utils/color_utils.dart';
import 'package:nim_teamkit_ui/helper/navigation_helper.dart';

class ConversationSearchStub extends StatelessWidget {
  const ConversationSearchStub({Key? key}) : super(key: key);

  OutlineInputBorder _border() => const OutlineInputBorder(
        gapPadding: 0,
        borderSide: BorderSide(
          color: Colors.transparent,
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
      child: TextField(
        readOnly: true,
        onTap: () {
          NavigationHelper.pushNamed(
              context, RouterConstants.PATH_GLOBAL_SEARCH_PAGE);
        },
        decoration: InputDecoration(
          fillColor: '#F2F4F5'.toColor(),
          filled: true,
          isCollapsed: true,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
          border: _border(),
          enabledBorder: _border(),
          focusedBorder: _border(),
          hintText: S.of(context).searchHint,
          hintStyle: TextStyle(fontSize: 14, color: '#A6ADB6'.toColor()),
          prefixIcon: const Icon(Icons.search),
        ),
      ),
    );
  }
}
