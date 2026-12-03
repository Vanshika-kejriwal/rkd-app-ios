import "package:business_app/screens/all_trans.dart";
import "package:business_app/widgets/CompletedDelivery.dart";
import "package:business_app/widgets/background.dart";
import "package:flutter/material.dart";
import "package:shared_preferences/shared_preferences.dart";

class MyTransactions extends StatefulWidget {
  const MyTransactions({super.key});

  @override
  State<MyTransactions> createState() => _MyTransactionsState();
}

class _MyTransactionsState extends State<MyTransactions> {
  int _currentidx = 0;
  String _userType = "";
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserType();
  }

  Future<void> _loadUserType() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      // Replace 'user_type' with your exact SharedPreferences key
      _userType = prefs.getString('UT') ?? "";
      _isLoading = false;
    });
  }

  bool get _isConsumer => ["consumer", "contractor", "supplier","employee"]
                    .contains(_userType.trim().toLowerCase()) ;

  List<Widget> get _pages {
    final list = <Widget>[
      const AllTrans(key: ValueKey("Outstanding"), leadtype: "Outstanding"),
      const AllTrans(key: ValueKey("Ledger"), leadtype: "Ledger"),
      const AllTrans(key: ValueKey("Invoices"), leadtype: "Invoices"),
      const AllTrans(key: ValueKey("BillDetail"), leadtype: "BillDetail"),
      const AllTrans(key: ValueKey("CNDN"), leadtype: "CNDN"),
    ];

    if (_isConsumer) {
      list.insert(
        3,
        const CompletedDelivery(),
      );
    }

    return list;
  }

  List<Widget> get _appBarTitles {
    final list = <Widget>[
      const Text("Unassigned Leads"),
      const Text("Open Leads"),
      const Text("Add New Lead"),
      const Text("All Leads"),
      const Text("Closed Leads"),
    ];

    if (_isConsumer) {
      list.insert(3, const Text("Deliveries"));
    }

    return list;
  }

  List<List<Widget>> get _appBarActions {
    final list = <List<Widget>>[
      const <Widget>[],
      const <Widget>[
        IconButton(icon: Icon(Icons.filter_list), onPressed: null),
      ],
      const <Widget>[],
      const <Widget>[
        IconButton(icon: Icon(Icons.filter_list), onPressed: null),
      ],
      const <Widget>[
        IconButton(icon: Icon(Icons.filter_list), onPressed: null),
      ],
    ];

    if (_isConsumer) {
      list.insert(
        3,
        const <Widget>[
          IconButton(icon: Icon(Icons.filter_list), onPressed: null),
        ],
      );
    }

    return list;
  }

  List<NavigationDestination> get _destinations {
    final list = <NavigationDestination>[
      const NavigationDestination(
        icon: Icon(Icons.receipt_long),
        label: "O/S",
      ),
      const NavigationDestination(
        icon: Icon(Icons.account_balance_wallet),
        label: "Ledger",
      ),
      const NavigationDestination(
        icon: Icon(Icons.description),
        label: "Bills",
      ),
      const NavigationDestination(
        icon: Icon(Icons.details),
        label: "Bill Detail",
      ),
      const NavigationDestination(
        icon: Icon(Icons.note_alt),
        label: "CN/DN",
      ),
    ];

    if (_isConsumer) {
      list.insert(
        3,
        const NavigationDestination(
          icon: Icon(Icons.local_shipping),
          label: "Deliveries",
        ),
      );
    }

    return list;
  }

  @override
  Widget build(BuildContext context) {
    // Show a loading indicator while reading SharedPreferences
    if (_isLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    final pages = _pages;
    final titles = _appBarTitles;
    final actions = _appBarActions;
    final destinations = _destinations;

    final safeIndex = _currentidx < pages.length ? _currentidx : 0;

    return Background(
      appbartitle: titles[safeIndex],
      appbar: false,
      appbaractions: actions[safeIndex],
      bottomvav: true,
      bottomNav: NavigationBar(
        selectedIndex: safeIndex,
        backgroundColor: const Color(0xFFFFBF4D),
        onDestinationSelected: (value) {
          setState(() {
            _currentidx = value;
          });
        },
        destinations: destinations,
      ),
      childs: pages[safeIndex],
    );
  }
}