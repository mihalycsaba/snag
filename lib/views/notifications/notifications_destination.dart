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

import 'package:material_ui/material_ui.dart';

import 'package:snag/views/notifications/created_builder.dart';
import 'package:snag/views/notifications/messages_builder.dart';
import 'package:snag/views/notifications/won_builder.dart';

enum NotificationsDestination {
  messages(MessagesBuilder()),
  won(WonBuilder()),
  created(CreatedBuilder());

  final Widget destination;
  const NotificationsDestination(this.destination);
}
