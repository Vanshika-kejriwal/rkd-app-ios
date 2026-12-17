import 'dart:convert';

import 'package:business_app/constants.dart';
import 'package:business_app/models/incentive.dart';
import 'package:business_app/widgets/CompLeadAnalytics.dart';
import 'package:business_app/widgets/background.dart';
import 'package:business_app/widgets/incentivedetail.dart';
import 'package:dropdown_search/dropdown_search.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:omni_datetime_picker/omni_datetime_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syncfusion_flutter_datagrid/datagrid.dart';

class IncentiveFilterModalSheet extends StatefulWidget {
  final List<ProductOption> allProducts;
  final List<CompanyOption> allCompanies;
  final List<String> initialProductIds; // Empty list [] = All Products
  final List<String> initialCompanyIds; // Empty list [] = All Companies
  final DateTimeRange initialDateRange;
  final DateTimeRange defaultFyDateRange;

  const IncentiveFilterModalSheet({
    super.key,
    required this.allProducts,
    required this.allCompanies,
    required this.initialProductIds,
    required this.initialCompanyIds,
    required this.initialDateRange,
    required this.defaultFyDateRange,
  });

  @override
  State<IncentiveFilterModalSheet> createState() =>
      _IncentiveFilterModalSheetState();
}

class _IncentiveFilterModalSheetState extends State<IncentiveFilterModalSheet> {
  late List<ProductOption> _selectedProducts;
  late List<CompanyOption> _selectedCompanies;
  late DateTimeRange _tempDateRange;

  @override
  void initState() {
    super.initState();
    _selectedProducts = widget.allProducts
        .where((p) => widget.initialProductIds.contains(p.id))
        .toList();
    _selectedCompanies = widget.allCompanies
        .where((c) => widget.initialCompanyIds.contains(c.id))
        .toList();
    _tempDateRange = widget.initialDateRange;
  }

  /// Returns union of companies for all selected products (or all companies if none selected)
  List<CompanyOption> get _filteredCompanies {
    if (_selectedProducts.isEmpty) return widget.allCompanies;

    final allowedCompanyIds =
        _selectedProducts.expand((p) => p.companyIds).toSet();

    if (allowedCompanyIds.isEmpty) return widget.allCompanies;

    return widget.allCompanies
        .where((c) => allowedCompanyIds.contains(c.id))
        .toList();
  }

  Future<void> _pickDateRange() async {
    final List<DateTime>? picked = await showOmniDateTimeRangePicker(
      context: context,
      startInitialDate: _tempDateRange.start,
      startFirstDate: DateTime(2000),
      startLastDate: DateTime(2100),
      endInitialDate: _tempDateRange.end,
      endFirstDate: DateTime(2020),
      endLastDate: DateTime(2035),
      type: OmniDateTimePickerType
          .date, // Change to .dateAndTime if you also want time spinners
      isForce2Digits: true,
      borderRadius: const BorderRadius.all(Radius.circular(16)),
      constraints: const BoxConstraints(
        maxWidth: 350,
        maxHeight: 650,
      ),
    );

    if (picked != null && picked.length == 2) {
      // Ensure start is always <= end even if user picked them in reverse
      final start = picked[0].isBefore(picked[1]) ? picked[0] : picked[1];
      final end = picked[0].isBefore(picked[1]) ? picked[1] : picked[0];

      setState(() {
        _tempDateRange = DateTimeRange(start: start, end: end);
      });
    }
  }

  void _resetAll() {
    setState(() {
      _selectedProducts = [];
      _selectedCompanies = [];
      _tempDateRange = widget.defaultFyDateRange;
    });
  }

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('dd MMM yyyy');
    final availableCompanies = _filteredCompanies;

    // Keep only selected companies that remain valid for the selected products
    final validSelectedCompanies = _selectedCompanies
        .where((sel) => availableCompanies.any((avail) => avail.id == sel.id))
        .toList();

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Filter Incentive',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  TextButton(
                    onPressed: _resetAll,
                    child: const Text('Reset to Default'),
                  ),
                ],
              ),
              const Divider(),
              const SizedBox(height: 12),

              // 1. MULTI-SELECT PRODUCT FILTER
              const Text(
                'Products',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              const SizedBox(height: 6),
              DropdownSearch<ProductOption>.multiSelection(
                items: (filter, loadProps) => widget.allProducts,
                selectedItems: _selectedProducts,
                itemAsString: (p) => p.name,
                compareFn: (a, b) => a.id == b.id,
                popupProps: const MultiSelectionPopupProps.dialog(
                  showSearchBox: true,
                  searchFieldProps: TextFieldProps(
                    decoration: InputDecoration(
                      hintText: 'Search products...',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  fit: FlexFit.loose,
                ),
                decoratorProps: const DropDownDecoratorProps(
                  decoration: InputDecoration(
                    hintText: 'All Products',
                    border: OutlineInputBorder(),
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                ),
                onSelected: (List<ProductOption> values) {
                  setState(() {
                    _selectedProducts = values;
                    // Prune any previously selected companies not offered by new product selection
                    final nextAllowed =
                        _filteredCompanies.map((c) => c.id).toSet();
                    _selectedCompanies = _selectedCompanies
                        .where((c) => nextAllowed.contains(c.id))
                        .toList();
                  });
                },
              ),
              const SizedBox(height: 16),

              // 2. MULTI-SELECT COMPANY FILTER
              const Text(
                'Companies',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              const SizedBox(height: 6),
              DropdownSearch<CompanyOption>.multiSelection(
                items: (filter, loadProps) => availableCompanies,
                selectedItems: validSelectedCompanies,
                itemAsString: (c) => c.name,
                compareFn: (a, b) => a.id == b.id,
                popupProps: const MultiSelectionPopupProps.dialog(
                  showSearchBox: true,
                  searchFieldProps: TextFieldProps(
                    decoration: InputDecoration(
                      hintText: 'Search companies...',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                      isDense: true,
                    ),
                  ),
                  fit: FlexFit.loose,
                ),
                decoratorProps: const DropDownDecoratorProps(
                  decoration: InputDecoration(
                    hintText: 'All Companies',
                    border: OutlineInputBorder(),
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                ),
                onSelected: (List<CompanyOption> values) {
                  setState(() => _selectedCompanies = values);
                },
              ),
              const SizedBox(height: 16),

              // 3. DATE RANGE FILTER (Defaults to Current FY)
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Date Range',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  InkWell(
                    onTap: () => setState(
                        () => _tempDateRange = widget.defaultFyDateRange),
                    child: Text(
                      'Current Month',
                      style: TextStyle(
                        fontSize: 12,
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
                  alignment: Alignment.centerLeft,
                ),
                icon: const Icon(Icons.date_range, size: 18),
                label: Text(
                  '${dateFmt.format(_tempDateRange.start)}  -  ${dateFmt.format(_tempDateRange.end)}',
                ),
                onPressed: _pickDateRange,
              ),
              const SizedBox(height: 24),

              // APPLY BUTTON
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onPressed: () {
                  Navigator.pop(
                    context,
                    FilterSelectionResult(
                      productIds: _selectedProducts.map((p) => p.id).toList(),
                      companyIds:
                          validSelectedCompanies.map((c) => c.id).toList(),
                      dateRange: _tempDateRange,
                    ),
                  );
                },
                child: const Text(
                  'Apply Filters',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ServiceIncentiveReport extends StatefulWidget {
  const ServiceIncentiveReport({super.key});

  @override
  State<ServiceIncentiveReport> createState() => _ServiceIncentiveReportState();
}

class _ServiceIncentiveReportState extends State<ServiceIncentiveReport> {
  List<String> selectedProductId = [];
  List<String> selectedCompanyId = [];
  late DateTimeRange selectedDateRange;
  String? currentReportId;
  bool isLoading = true;
  String? errorMessage;
  // Dropdown Options
  List<ProductOption> allProducts = [];
  List<CompanyOption> allCompanies = [];
  List<EmployeeIncentive> employeeStats = [];
  late IncentiveDataSource incentiveDataSource;
  late CalculationsheetDataSource _calculatondatasource;

  DateTimeRange _getCurrentMonth() {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, 1);
    // Passing day 0 of the next month gives the last day of the current month.
    final end = DateTime(now.year, now.month + 1, 0);

    return DateTimeRange(
      start: start,
      end: end,
    );
  }

  Future<void> _openFilterModal() async {
    final result = await showModalBottomSheet<FilterSelectionResult>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => IncentiveFilterModalSheet(
        allProducts: allProducts,
        allCompanies: allCompanies,
        initialProductIds: selectedProductId,
        initialCompanyIds: selectedCompanyId,
        initialDateRange: selectedDateRange,
        defaultFyDateRange: _getCurrentMonth(),
      ),
    );

    if (result != null) {
      setState(() {
        selectedProductId = result.productIds;
        selectedCompanyId = result.companyIds;
        selectedDateRange = result.dateRange;
        // _explodeIdx = null;
        // selectedCategory = null;
      });
      _fetchAnalytics();
    }
  }

  Future<void> _fetchAnalytics() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final startStr = DateFormat('yyyy-MM-dd').format(selectedDateRange.start);
      final endStr = DateFormat('yyyy-MM-dd').format(selectedDateRange.end);

      final prefs = await SharedPreferences.getInstance();
      final isEmployee = prefs.getString('UT')?.toLowerCase() == 'employee';
      final loggedInEmployeeName =
          (prefs.getString('NAME') ?? '').trim().toLowerCase();

      final uri = Uri.parse('$baseuri/api/service_incentive_report/').replace(
        queryParameters: {
          'start_date': startStr,
          'end_date': endStr,
          'product_id':
              selectedProductId.isEmpty ? 'all' : selectedProductId.join(','),
          'company_id':
              selectedCompanyId.isEmpty ? 'all' : selectedCompanyId.join(','),
        },
      );
      print('Fetching incentive report from: $uri');
      final response = await http.get(uri);
      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');
      if (response.statusCode != 200) {
        throw Exception('Failed to load report (${response.statusCode})');
      }

      final List<dynamic> decodedList =
          jsonDecode(response.body) as List<dynamic>;
      String? extractedReportId;
      final List employeeMaps = [];
      for (final item in decodedList) {
        if (item is Map<String, dynamic>) {
          if (item.containsKey('report_id') &&
              !item.containsKey('employee_name')) {
            extractedReportId = item['report_id']?.toString();
          } else {
            employeeMaps.add(item);
          }
        }
      }

      final parsedStats =
          employeeMaps.map((item) => EmployeeIncentive.fromJson(item)).toList();

      final filteredEmployeeStats = isEmployee
          ? parsedStats.where((stat) {
              final empName = stat.name.trim().toLowerCase();
              return empName == 'unassigned' ||
                  (loggedInEmployeeName.isNotEmpty &&
                      empName == loggedInEmployeeName);
            }).toList()
          : parsedStats;

      if (!mounted) return;
      setState(() {
        currentReportId = extractedReportId;
        employeeStats = filteredEmployeeStats;
        incentiveDataSource = IncentiveDataSource(stats: employeeStats);
        _calculatondatasource =
            CalculationsheetDataSource(stats: employeeStats);
        isLoading = false;
      });
    } catch (e) {
      print('Error fetching incentive report: $e');
      if (!mounted) return;
      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  String get _selectedProductLabel {
    if (selectedProductId.isEmpty) return 'All Products';

    final matchedNames = selectedProductId.map((id) {
      return allProducts
          .firstWhere(
            (p) => p.id == id,
            orElse: () => ProductOption(id: id, name: id, companyIds: []),
          )
          .name;
    }).toList();

    if (matchedNames.length == 1) return matchedNames.first;
    return '${matchedNames.length} Products'; // Or matchedNames.join(', ')
  }

  String get _selectedCompanyLabel {
    if (selectedCompanyId.isEmpty) return 'All Companies';

    final matchedNames = selectedCompanyId.map((id) {
      return allCompanies
          .firstWhere(
            (c) => c.id == id,
            orElse: () => CompanyOption(id: id, name: id),
          )
          .name;
    }).toList();

    if (matchedNames.length == 1) return matchedNames.first;
    return '${matchedNames.length} Companies'; // Or matchedNames.join(', ')
  }

  List<GridColumn> _buildColumns() {
    Widget header(String text, {bool alignRight = false}) {
      return Container(
        alignment: alignRight ? Alignment.centerRight : Alignment.centerLeft,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Text(
          text,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      );
    }

    return [
      GridColumn(
        columnName: 'employee',
        minimumWidth: 150,
        columnWidthMode: ColumnWidthMode.auto,
        label: header('Employee'),
      ),
      GridColumn(
        columnName: 'service',
        width: 120,
        label: header('Service', alignRight: true),
      ),
      GridColumn(
        columnName: 'complain',
        width: 120,
        label: header('Complain', alignRight: true),
      ),
      GridColumn(
        columnName: 'amc',
        width: 120,
        label: header('AMC', alignRight: true),
      ),
      GridColumn(
        visible: selectedProductId.isEmpty && selectedCompanyId.isEmpty,
        columnName: 'project',
        width: 140,
        label: header('Project Reg.', alignRight: true),
      ),
      GridColumn(
        visible: selectedProductId.isEmpty && selectedCompanyId.isEmpty,
        columnName: 'site',
        width: 130,
        label: header('Site Info', alignRight: true),
      ),
      GridColumn(
        columnName: 'total',
        width: 130,
        label: header('Total', alignRight: true),
      ),
    ];
  }

  void _onCalculationCellTap(DataGridCellTapDetails details) {
    const int headerRowCount = 2; // 1 stacked header row + 1 column header row
    final int dataRowIndex = details.rowColumnIndex.rowIndex - headerRowCount;
    if (dataRowIndex < 0) return;

    final colName = details.column.columnName;
    if (colName != 'serviceLeads' && colName != 'complainLeads' && colName != 'amcCount' && colName != 'projRegCount' && colName != 'siteInfoCount') return;

    if (currentReportId == null || currentReportId!.isEmpty) return;

    final target =
        _calculatondatasource.targetForRowIndex(dataRowIndex, colName);
    if (target == null || target.count <= 0) return;
    if (kDebugMode) {
      print(
        'Tapped on $colName for employee ${target.employeeName}, section ${target.section}, bucket ${target.bucket}, count ${target.count}');
    }
    openLeadDrilldownPopup(
      context: context,
      reportId: currentReportId!,
      employeeName: target.employeeName,
      section: target.section,
      bucket: target.bucket,
    );
    // open detail popup
    // Navigator.push(
    //   context,
    //   MaterialPageRoute(
    //     builder: (_) => IncentiveLeadDrilldownPage(
    //       reportId: currentReportId!,
    //       employeeName: target.employeeName,
    //       section: target.section,
    //       bucket: target.bucket,
    //     ),
    //   ),
    // );
  }

  void openLeadDrilldownPopup({
    required BuildContext context,
    required String reportId,
    required String employeeName,
    required String section,
    required String bucket,
  }) {
    showDialog(
      context: context,
      builder: (BuildContext dialogContext) {
        return LeadDrilldownDialog(
          reportId: reportId,
          employeeName: employeeName,
          section: section,
          bucket: bucket,
        );
      },
    );
  }

  Widget buildCalculationGrid() {
    Widget headerCell(String label, {Alignment alignment = Alignment.center}) {
      return Container(
        alignment: alignment,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
      );
    }

    return SfDataGrid(
      source: _calculatondatasource,
      onCellTap: _onCalculationCellTap,
      frozenColumnsCount: 1,
      shrinkWrapRows: true,
      verticalScrollPhysics: const NeverScrollableScrollPhysics(),
      gridLinesVisibility: GridLinesVisibility.none,
      headerGridLinesVisibility: GridLinesVisibility.both,
      rowHeight: 36,
      headerRowHeight: 34,
      columns: [
        GridColumn(
          columnName: 'employee',
          width: 160,
          label: headerCell('Employee', alignment: Alignment.centerLeft),
        ),
        GridColumn(
          columnName: 'serviceType',
          width: 90,
          label: headerCell('Type', alignment: Alignment.centerLeft),
        ),
        GridColumn(
          columnName: 'serviceLeads',
          width: 80,
          label: headerCell('Leads', alignment: Alignment.centerRight),
        ),
        GridColumn(
          columnName: 'serviceIncentive',
          width: 110,
          label: headerCell('Incentive', alignment: Alignment.centerRight),
        ),
        GridColumn(
          columnName: 'complainType',
          width: 90,
          label: headerCell('Type', alignment: Alignment.centerLeft),
        ),
        GridColumn(
          columnName: 'complainLeads',
          width: 80,
          label: headerCell('Leads', alignment: Alignment.centerRight),
        ),
        GridColumn(
          columnName: 'complainIncentive',
          width: 110,
          label: headerCell('Incentive', alignment: Alignment.centerRight),
        ),
        // AMC
        GridColumn(
          columnName: 'amcCount',
          width: 105,
          label: headerCell('Number of', alignment: Alignment.centerRight),
        ),
        GridColumn(
          columnName: 'amcIncentive',
          width: 130,
          label:
              headerCell('Incentive', alignment: Alignment.centerRight),
        ),
        // Proj Reg
        GridColumn(
          columnName: 'projRegCount',
          width: 105,
          label: headerCell('Number of', alignment: Alignment.centerRight),
        ),
        GridColumn(
          columnName: 'projRegIncentive',
          width: 130,
          label:
              headerCell('Incentive Amount', alignment: Alignment.centerRight),
        ),
        // Site Info
        GridColumn(
          columnName: 'siteInfoCount',
          width: 105,
          label: headerCell('Number of', alignment: Alignment.centerRight),
        ),
        GridColumn(
          columnName: 'siteInfoIncentive',
          width: 130,
          label:
              headerCell('Incentive Amount', alignment: Alignment.centerRight),
        ),
      ],
      stackedHeaderRows: [
        StackedHeaderRow(cells: [
          StackedHeaderCell(
            columnNames: ['employee'],
            child: headerCell(''),
          ),
          StackedHeaderCell(
            columnNames: ['serviceType', 'serviceLeads', 'serviceIncentive'],
            child: headerCell('Service'),
          ),
          StackedHeaderCell(
            columnNames: ['complainType', 'complainLeads', 'complainIncentive'],
            child: headerCell('Complain'),
          ),
          StackedHeaderCell(
            columnNames: ['amcCount', 'amcIncentive'],
            child: headerCell('AMC'),
          ),
          StackedHeaderCell(
            columnNames: ['projRegCount', 'projRegIncentive'],
            child: headerCell('Proj Reg'),
          ),
          StackedHeaderCell(
            columnNames: ['siteInfoCount', 'siteInfoIncentive'],
            child: headerCell('Site Info'),
          ),
        ]),
      ],
    );
  }

  Future<void> _loadInitialData() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      print(
          'Fetching incentive filter options from: $baseuri/api/incentive-filter-options/');
      final response =
          await http.get(Uri.parse('$baseuri/api/incentive-filter-options/'));
      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');
      if (response.statusCode != 200) {
        throw Exception('Failed to load options (${response.statusCode})');
      }

      final Map<String, dynamic> decoded =
          jsonDecode(response.body) as Map<String, dynamic>;

      final rawProducts = (decoded['products'] as List<dynamic>? ?? []);
      final rawCompanies = (decoded['companies'] as List<dynamic>? ?? []);

      final parsedProducts = rawProducts
          .map((item) => ProductOption.fromJson(item as Map<String, dynamic>))
          .toList();
      final parsedCompanies = rawCompanies
          .map((item) => CompanyOption.fromJson(item as Map<String, dynamic>))
          .toList();

      if (!mounted) return;
      setState(() {
        allProducts = parsedProducts;
        allCompanies = parsedCompanies;
      });

      await _fetchAnalytics();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    selectedDateRange = _getCurrentMonth();
    incentiveDataSource = IncentiveDataSource(stats: []);
    _loadInitialData();
  }

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('dd MMM yy');
    return Background(
      appbartitle: const Text("Service Incentive"),
      appbaractions: const [],
      appbar: true,
      childs: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              InkWell(
                onTap: _openFilterModal,
                child: Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  color: Theme.of(context)
                      .colorScheme
                      .surfaceContainerHighest
                      .withValues(alpha: 0.5),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        const Icon(Icons.tune, size: 16),
                        const SizedBox(width: 8),
                        Chip(
                          label: Text(_selectedProductLabel,
                              style: const TextStyle(fontSize: 12)),
                          visualDensity: VisualDensity.compact,
                        ),
                        const SizedBox(width: 6),
                        Chip(
                          label: Text(_selectedCompanyLabel,
                              style: const TextStyle(fontSize: 12)),
                          visualDensity: VisualDensity.compact,
                        ),
                        const SizedBox(width: 6),
                        Chip(
                          label: Text(
                            '${dateFmt.format(selectedDateRange.start)} - ${dateFmt.format(selectedDateRange.end)}',
                            style: const TextStyle(fontSize: 12),
                          ),
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (isLoading)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (errorMessage != null)
                Padding(
                  padding: const EdgeInsets.all(32),
                  child: Center(child: Text(errorMessage!)),
                )
              else if (employeeStats.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: Center(child: Text("No data available")),
                )
              else ...[
                SfDataGrid(
                  source: incentiveDataSource,
                  columns: _buildColumns(),
                  frozenColumnsCount: 1,
                  shrinkWrapRows: true,
                  verticalScrollPhysics: const NeverScrollableScrollPhysics(),
                  columnWidthMode: ColumnWidthMode.none,
                  gridLinesVisibility: GridLinesVisibility.both,
                  headerGridLinesVisibility: GridLinesVisibility.both,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Calculation Sheet',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 4),
                buildCalculationGrid(),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
