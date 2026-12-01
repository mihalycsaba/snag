// Copyright (C) 2025 Mihaly Csaba
//
// This file is part of Snag.
//
// Snag is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, either version 3 of the License, or
// (at your option) any later version.
//
// Snag is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with Snag.  If not, see <https://www.gnu.org/licenses/>.

import 'dart:async';

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:html/dom.dart' as dom;
import 'package:html/parser.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:snag/common/functions/initialize_notifications.dart';
import 'package:snag/common/functions/paging_functions.dart';
import 'package:snag/common/paged_progress_indicator.dart';
import 'package:snag/common/vars/globals.dart';
import 'package:snag/nav/custom_drawer.dart';
import 'package:snag/nav/custom_drawer_appbar.dart';
import 'package:snag/nav/pages.dart';
import 'package:snag/provider_models/giveaway_filter_provider.dart';
import 'package:snag/provider_models/theme_provider.dart';
import 'package:snag/views/giveaways/functions/change_giveaway_state.dart';
import 'package:snag/views/giveaways/functions/fetch_giveaway_list.dart';
import 'package:snag/views/giveaways/functions/parse_giveaway_list.dart';
import 'package:snag/views/giveaways/giveaway/giveaway_filter.dart';
import 'package:snag/views/giveaways/giveaway/giveaway_list_tile.dart';
import 'package:snag/views/giveaways/giveaway/giveaway_model.dart';
import 'package:snag/views/misc/logged_out.dart';

class GiveawayList extends StatefulWidget {
  const GiveawayList({super.key, required this.page});
  final GiveawayPages page;

  @override
  State<GiveawayList> createState() => _GiveawayListState();
}

class _GiveawayListState extends State<GiveawayList> with WidgetsBindingObserver {
  bool _hasNextPage = true;
  late final PagingController<int, GiveawayListModel> _pagingController =
      PagingController<int, GiveawayListModel>(
    getNextPageKey: (state) => getNextPageKey(
      state: state,
      hasNextPage: _hasNextPage,
    ),
    fetchPage: (pageKey) => fetchPage<GiveawayListModel>(
      pageKey: pageKey,
      fetcher: fetchGiveawayList,
      url: widget.page.url + context.read<GiveawayFilterProvider>().filter,
      parser: _parseGiveawayList,
      context: context,
      pagingController: _pagingController,
      hasNextPage: _hasNextPage,
      updateHasNextPage: (hasNextPage) => _hasNextPage = hasNextPage,
    ),
  );
  final FlutterLocalNotificationsPlugin _status = FlutterLocalNotificationsPlugin();
  bool _refresh = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  void _refreshGiveaways() {
    _hasNextPage = refreshList<GiveawayListModel>(pagingController: _pagingController);
  }

  List<GiveawayListModel> _parseGiveawayList(String data, int pageKey) {
    List<GiveawayListModel> giveaways = [];
    dom.Document document = parse(data);
    if (document.getElementsByClassName('pinned-giveaways').isEmpty) {
      document.getElementsByClassName('giveaway__row-outer-wrap').forEach((element) {
        giveaways.add(parseGiveawayListElement(element: element));
      });
    } else {
      if (pageKey == 1 && widget.page.name == 'All' || widget.page.name == 'Multiple') {
        parse(document.getElementsByClassName('pinned-giveaways')[0].innerHtml)
            .getElementsByClassName('giveaway__row-outer-wrap')
            .forEach((element) {
          giveaways.add(parseGiveawayListElement(element: element, bold: true));
        });
      }
      parse(document.getElementsByClassName('widget-container')[0].innerHtml)
          .children[0]
          .children[1]
          .children[1]
          .children[3]
          .getElementsByClassName('giveaway__row-outer-wrap')
          .forEach((element) {
        giveaways.add(parseGiveawayListElement(element: element));
      });
    }
    return giveaways;
  }

  @override
  void dispose() {
    _pagingController.dispose();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        if (_refresh) {
          _refresh = false;
          _refreshGiveaways();
        }
        break;
      case AppLifecycleState.paused:
        Timer(const Duration(seconds: 300), () => _refresh = true);
        break;
      default:
    }
  }

  @override
  Widget build(BuildContext context) {
    initializeNotifications(_status, context);
    return isLoggedIn
        ? Scaffold(
            appBar: CustomDrawerAppBar(
              name: widget.page.name,
              showPoints: true,
              filter: GiveawayFilter(refresh: _refreshGiveaways),
            ),
            drawer: const CustomDrawer(giveawaysOpen: true),
            body: Center(
                child: RefreshIndicator(
              onRefresh: () => Future.sync(() => _refreshGiveaways()),
              child: Consumer<ThemeProvider>(
                builder: (context, theme, child) =>
                    PagingListener<int, GiveawayListModel>(
                  controller: _pagingController,
                  builder: (context, state, fetchNextPage) =>
                      PagedListView<int, GiveawayListModel>(
                    itemExtent:
                        CustomPagedListTheme.itemExtent + addItemExtent(theme.fontSize),
                    state: state,
                    fetchNextPage: fetchNextPage,
                    builderDelegate: PagedChildBuilderDelegate<GiveawayListModel>(
                      itemBuilder: (context, giveaway, index) => GiveawayListTile(
                        giveaway: giveaway,
                        onTileChange: () =>
                            changeGiveawayState(giveaway, context, setState),
                      ),
                      newPageProgressIndicatorBuilder: (context) =>
                          const PagedProgressIndicator(),
                    ),
                  ),
                ),
              ),
            )))
        : const LoggedOut();
  }
}
