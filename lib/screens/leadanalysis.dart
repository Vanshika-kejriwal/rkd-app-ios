import "package:business_app/services/notification_service.dart";
import "package:business_app/widgets/CompLeadAnalytics.dart";
import "package:business_app/widgets/InstAssign.dart";
import "package:business_app/widgets/background.dart";
import "package:business_app/widgets/completed_ins.dart" hide Icon;
import "package:business_app/widgets/installation_master.dart";
import "package:business_app/widgets/pending_ins.dart";
import "package:flutter/material.dart";
import "package:shared_preferences/shared_preferences.dart";
// Removed go_router import

class LeadsAnalysis extends StatefulWidget {
  bool? fromForm;
  bool assignExisting;

  Map<String, dynamic>? leadinfo;
  LeadsAnalysis(
      {super.key,
      this.fromForm = false,
      this.assignExisting = false,
      this.leadinfo});

  @override
  State<LeadsAnalysis> createState() => _LeadsAnalysisState();
}

class _LeadsAnalysisState extends State<LeadsAnalysis> {
  bool _assignExisting = false;
  Map<String, dynamic>? _leadinfo;
  NotificationService notificationService = NotificationService();
  final List<Widget> _appbaraction = [];
  String _loginut = "";
  int _currentidx = 0;
  @override
  void initState() {
    super.initState();
    _loadUserType(); // renamed for clarity
  }

  Future<void> _loadUserType() async {
    final prefs = await SharedPreferences.getInstance();
    final ut = prefs.getString("UT") ?? "";
    if (mounted) {
      setState(() {
        _loginut = ut;
      });
    }
    print("Login User Type: $_loginut");
  }

  // Generate destinations dynamically
  List<NavigationDestination> _getDestinations() {
    return [
      NavigationDestination(icon: Icon(Icons.assignment), label: "Pending"),
      const NavigationDestination(
          icon: Icon(Icons.done_all), label: "Completed"),
      if (_loginut.toLowerCase() == "admin")
        const NavigationDestination(
            icon: Icon(Icons.settings), label: "Inst Mast"),
    ];
  }

  // Generate pages dynamically to match destinations
  List<Widget> _getPages() {
    return [
      PendingIns(
          assignlead: (assignExisting, leadinfo) =>
              _navigateToAssign(assignExisting, leadinfo)),
      CompletedIns(
          assignlead: (assignExisting, leadinfo) =>
              _navigateToAssign(assignExisting, leadinfo)),
      if (_loginut.toLowerCase() == "admin") InstMast(),
    ];
  }

  void _navigateToAssign(bool existing, Map<String, dynamic>? info) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            InstAssign(assignExisting: existing, leadinfo: info),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Define these INSIDE build so they refresh when _loginut updates
    final List<NavigationDestination> destinations = [
      const NavigationDestination(
          icon: Icon(Icons.assignment), label: "Pending"),
      const NavigationDestination(
          icon: Icon(Icons.done), label: "Completed"),
      // const NavigationDestination(
      //     icon: Icon(Icons.add), label: "New Installation"),
    ];

    final List<Widget> pageList = [
      LeadsDashboardScreen(key: ValueKey("open"), type: "open"),
      LeadsDashboardScreen(key: ValueKey("closed"), type: "closed")
      // CompletedIns(assignlead: (assign, info) => _handleNav(assign, info)),
      // AddExternalIns()
    ];

    // Add the Admin specific items only if condition is met
    // if (_loginut.toLowerCase() == "admin") {
    //   destinations.add(const NavigationDestination(
    //       icon: Icon(Icons.settings), label: "Inst Mast"));
    //   pageList.add(InstMast());
    // }
    // if ((_loginut.toLowerCase() == "admin") ||
    //     (_loginut.toLowerCase() == "employee")) {
    //   destinations.insert(
    //     1,
    //     const NavigationDestination(
    //         icon: Icon(Icons.assignment), label: "Open"),
    //   );
    //   pageList.insert(
    //     1,
    //     const AllLeads(
    //         key: ValueKey("Open"), leadtype: "Open", type: "INSTALLATION"),
    //   );
    // }

    return Background(
      appbaractions: const [],
      appbartitle: const Text(""),
      appbar: false,
      bottomvav: true,
      bottomNav: NavigationBar(
        selectedIndex: _currentidx >= destinations.length ? 0 : _currentidx,
        backgroundColor: Color(0xFFFFBF4D),
        onDestinationSelected: (value) {
          setState(() {
            _currentidx = value;
          });
        },
        destinations: destinations,
      ),
      // Show a small loader if _loginut is still empty (optional)
      childs: pageList[_currentidx],
    );
  }

// Helper for your navigation logic
  void _handleNav(bool assignExisting, Map<String, dynamic>? leadinfo) {
    setState(() {
      _assignExisting = assignExisting;
      _leadinfo = leadinfo;
    });
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            InstAssign(assignExisting: _assignExisting, leadinfo: _leadinfo),
      ),
    ).then( (value) {
      // Refresh the state when returning from InstAssign
      setState(() {
       if(value == true) {
         _currentidx = 1;
       }else{
          _currentidx = 0;
        } // or any other index you want to reset to
      });
    });
  }
}
