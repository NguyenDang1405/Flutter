import 'package:intl/intl.dart';

String fmtDate(DateTime d) => DateFormat('MMM d, yyyy').format(d);
String fmtMoney(double v) => NumberFormat.currency(symbol: '\$', decimalDigits: 2).format(v);
