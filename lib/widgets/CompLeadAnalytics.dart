import 'dart:convert';
import 'package:business_app/constants.dart';
import 'package:business_app/widgets/background.dart';
import 'package:dropdown_search/dropdown_search.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:omni_datetime_picker/omni_datetime_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

// ============================================================================
// CONFIGURATION (Update your API Base URL and Token retrieval here)
// ============================================================================

const String kBaseUrl = 'https://your-domain.com/api';

Future<String?> _getAuthToken() async {
  // Replace with your SharedPreferences / FlutterSecureStorage token lookup
  return 'your_jwt_or_drf_token';
}

// ============================================================================
// 1. DATA MODELS
// ============================================================================

class LeadsAnalyticsResponse {
  final List<SummaryItem> summary;
  final List<EmployeeStat> employeeStats;

  LeadsAnalyticsResponse({
    required this.summary,
    required this.employeeStats,
  });

  factory LeadsAnalyticsResponse.fromJson(Map<String, dynamic> json) {
    return LeadsAnalyticsResponse(
      summary: (json['summary'] as List<dynamic>? ?? [])
          .map((item) => SummaryItem.fromJson(item as Map<String, dynamic>))
          .toList(),
      employeeStats: (json['employee_stats'] as List<dynamic>? ?? [])
          .map((item) => EmployeeStat.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}

class SummaryItem {
  final String key; // 'installations', 'service', 'complaints'
  final String label; // 'Installations', 'Service', 'Complaints'
  final int count;

  SummaryItem({
    required this.key,
    required this.label,
    required this.count,
  });

  factory SummaryItem.fromJson(Map<String, dynamic> json) {
    return SummaryItem(
      key: json['key']?.toString() ?? '',
      label: json['label']?.toString() ?? '',
      count: (json['count'] as num?)?.toInt() ?? 0,
    );
  }
}

class EmployeeStat {
  final int employeeId;
  final String name;
  final int installations;
  final int service;
  final int complaints;
  final int newlead;
  final int total;

  EmployeeStat({
    required this.employeeId,
    required this.name,
    required this.installations,
    required this.service,
    required this.complaints,
    required this.newlead,
    required this.total,
  });

  factory EmployeeStat.fromJson(Map<String, dynamic> json) {
    // print(json);
    return EmployeeStat(
      employeeId: (json['employee_id'] as num?)?.toInt() ?? 0,
      name: json['employee_name']?.toString() ?? 'Unassigned',
      installations: (json['installations'] as num?)?.toInt() ?? 0,
      service: (json['service'] as num?)?.toInt() ?? 0,
      complaints: (json['complains'] as num?)?.toInt() ?? 0,
      newlead: (json['new leads'] as num?)?.toInt() ?? 0,
      total: (json['total'] as num?)?.toInt() ?? 0,
    );
  }

  int getCountByCategory(String categoryKey) {
    switch (categoryKey) {
      case 'installations':
        return installations;
      case 'service':
        return service;
      case 'complaints':
        return complaints;
      case 'new leads':
        return newlead;
      default:
        return total;
    }
  }
}

class FilterOptionsResponse {
  final List<CompanyOption> companies;
  final List<ProductOption> products;

  FilterOptionsResponse({
    required this.companies,
    required this.products,
  });

  factory FilterOptionsResponse.fromJson(Map<String, dynamic> json) {
    return FilterOptionsResponse(
      companies: (json['companies'] as List<dynamic>? ?? [])
          .map((item) => CompanyOption.fromJson(item as Map<String, dynamic>))
          .toList(),
      products: (json['products'] as List<dynamic>? ?? [])
          .map((item) => ProductOption.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
  }
}

class CompanyOption {
  final String id;
  final String name;

  CompanyOption({required this.id, required this.name});

  factory CompanyOption.fromJson(Map<String, dynamic> json) {
    return CompanyOption(
      id: json['id'].toString(),
      name: json['name']?.toString() ?? '',
    );
  }
}

class ProductOption {
  final String id;
  final String name;
  final List<String> companyIds;

  ProductOption({
    required this.id,
    required this.name,
    required this.companyIds,
  });

  factory ProductOption.fromJson(Map<String, dynamic> json) {
    return ProductOption(
      id: json['id'].toString(),
      name: json['name']?.toString() ?? '',
      companyIds: (json['company_ids'] as List<dynamic>? ?? [])
          .map((e) => e.toString())
          .toList(),
    );
  }
}

// ============================================================================
// 2. API SERVICE
// ============================================================================

class AnalyticsApiService {
  final String baseUrl;
  final Future<String?> Function() getAuthToken;

  AnalyticsApiService({
    this.baseUrl = kBaseUrl,
    this.getAuthToken = _getAuthToken,
  });

  Future<Map<String, String>> _headers() async {
    final token = await getAuthToken();
    return {
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null && token.isNotEmpty) 'Authorization': 'Bearer $token',
    };
  }

  Future<FilterOptionsResponse> fetchFilterOptions() async {
    final uri = Uri.parse('$baseuri/api/dashboard/filter-options/');
    final response = await http.get(uri, headers: await _headers());

    if (response.statusCode == 200) {
      return FilterOptionsResponse.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to load filter options (${response.statusCode})');
    }
  }

  Future<LeadsAnalyticsResponse> fetchLeadsAnalytics({
    required String type,
    required String productId,
    required String companyId,
    required String startDate,
    required String endDate,
  }) async {
    final queryParams = {
      'type': type,
      'product_id': productId,
      'company_id': companyId,
      'start_date': startDate,
      'end_date': endDate,
    };

    final uri = Uri.parse('$baseuri/api/dashboard/comp-leads-analytics/')
        .replace(queryParameters: queryParams);

    final response = await http.get(uri, headers: await _headers());

    if (response.statusCode == 200) {
      return LeadsAnalyticsResponse.fromJson(jsonDecode(response.body));
    } else {
      throw Exception('Failed to load analytics (${response.statusCode})');
    }
  }
}

// ============================================================================
// 3. STATEFUL MODAL BOTTOM SHEET FOR FILTERS
// ============================================================================

class FilterSelectionResult {
  final List<String> productIds;
  final List<String> companyIds;
  final DateTimeRange dateRange;

  FilterSelectionResult({
    required this.productIds,
    required this.companyIds,
    required this.dateRange,
  });
}

class LeadsFilterModalSheet extends StatefulWidget {
  final List<ProductOption> allProducts;
  final List<CompanyOption> allCompanies;
  final List<String> initialProductIds; // Empty list [] = All Products
  final List<String> initialCompanyIds; // Empty list [] = All Companies
  final DateTimeRange initialDateRange;
  final DateTimeRange defaultFyDateRange;

  const LeadsFilterModalSheet({
    super.key,
    required this.allProducts,
    required this.allCompanies,
    required this.initialProductIds,
    required this.initialCompanyIds,
    required this.initialDateRange,
    required this.defaultFyDateRange,
  });

  @override
  State<LeadsFilterModalSheet> createState() => _LeadsFilterModalSheetState();
}

class _LeadsFilterModalSheetState extends State<LeadsFilterModalSheet> {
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
                    'Filter Analytics',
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
                      'Current FY',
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

// ============================================================================
// 4. MAIN DASHBOARD SCREEN WIDGET
// ============================================================================

class LeadsDashboardScreen extends StatefulWidget {
  final AnalyticsApiService? apiService;
  final String? type;
  const LeadsDashboardScreen({super.key, this.apiService, this.type});

  @override
  State<LeadsDashboardScreen> createState() => _LeadsDashboardScreenState();
}

class _LeadsDashboardScreenState extends State<LeadsDashboardScreen> {
  late final AnalyticsApiService _apiService;

  // Active Filters
  List<String> selectedProductId = [];
  List<String> selectedCompanyId = [];
  late DateTimeRange selectedDateRange;
  int? _explodeIdx;
  // Dropdown Options
  List<ProductOption> allProducts = [];
  List<CompanyOption> allCompanies = [];

  // Chart & UI State
  String? selectedCategory; // null = all collapsed -> stacked bar chart
  int chartResetKey = 0;
  bool isLoading = true;
  String? errorMessage;

  List<SummaryItem> summaryData = [];
  List<EmployeeStat> employeeStats = [];

  @override
  void initState() {
    super.initState();
    _apiService = widget.apiService ?? AnalyticsApiService();
    selectedDateRange = _getCurrentFinancialYear();
    _loadInitialData();
  }

  /// Defaults to Current Indian Financial Year (Apr 1 - Mar 31)
  DateTimeRange _getCurrentFinancialYear() {
    final now = DateTime.now();
    final fyStartYear = now.month >= 4 ? now.year : now.year - 1;
    return DateTimeRange(
      start: DateTime(fyStartYear, 4, 1),
      end: DateTime(fyStartYear + 1, 3, 31),
    );
  }

  Future<void> _loadInitialData() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final options = await _apiService.fetchFilterOptions();
      allProducts = options.products;
      allCompanies = options.companies;
      await _fetchAnalytics();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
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
      final isEmployee = prefs.getString('UT')?.toLowerCase() == "employee";
      final loggedInEmployeeName =
          (prefs.getString('NAME') ?? '').trim().toLowerCase();
      final result = await _apiService.fetchLeadsAnalytics(
        type: widget.type!,
        productId:
            selectedProductId.isEmpty ? 'all' : selectedProductId.join(','),
        companyId:
            selectedCompanyId.isEmpty ? 'all' : selectedCompanyId.join(','),
        startDate: startStr,
        endDate: endStr,
      );
      final filteredEmployeeStats = isEmployee
        ? result.employeeStats.where((stat) {
            final empName = stat.name.trim().toLowerCase();
            return empName == 'unassigned' ||
                (loggedInEmployeeName.isNotEmpty &&
                    empName == loggedInEmployeeName);
          }).toList()
        : result.employeeStats;
      if (!mounted) return;
      setState(() {
        summaryData = result.summary;

        employeeStats = filteredEmployeeStats;
        selectedCategory = null; // Collapse slices when new data loads
        chartResetKey++;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        errorMessage = e.toString();
        isLoading = false;
      });
    }
  }

  bool get _useLogScale {
    final values = selectedCategory == null
        ? employeeStats.map((e) => e.total).where((v) => v > 0).toList()
        : employeeStats
            .map((e) => e.getCountByCategory(selectedCategory!))
            .where((v) => v > 0)
            .toList();

    if (values.length < 2) return false;

    final maxVal = values.reduce((a, b) => a > b ? a : b);
    final minVal = values.reduce((a, b) => a < b ? a : b);

    return maxVal >= 25 && (maxVal / minVal) >= 15;
  }
  
  bool _isEmployee = false;

  bool get isEmployee => _isEmployee;

  Future<void> loadUserRole() async {
    final prefs = await SharedPreferences.getInstance();
    _isEmployee = prefs.getBool('is_employee') ?? false;
  }

  Future<void> _openFilterModal() async {
    final result = await showModalBottomSheet<FilterSelectionResult>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => LeadsFilterModalSheet(
        allProducts: allProducts,
        allCompanies: allCompanies,
        initialProductIds: selectedProductId,
        initialCompanyIds: selectedCompanyId,
        initialDateRange: selectedDateRange,
        defaultFyDateRange: _getCurrentFinancialYear(),
      ),
    );

    if (result != null) {
      setState(() {
        selectedProductId = result.productIds;
        selectedCompanyId = result.companyIds;
        selectedDateRange = result.dateRange;
        _explodeIdx = null;
        selectedCategory = null;
      });
      _fetchAnalytics();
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

  Color? _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'installations':
        return Colors.orange[700];
      case 'service':
        return Colors.yellow;
      case 'complaints':
        return Colors.green[400];
      default:
        return Colors.white;
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFmt = DateFormat('dd MMM yy');
    return Background(
      appbar: true,
      childs: Column(
        children: [
          // Active Filter Summary Bar (Tapping opens the Modal Bottom Sheet)
          InkWell(
            onTap: _openFilterModal,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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

          // Charts Body
          Expanded(
            child: _buildBody(),
          ),
        ],
      ),
      appbartitle: const Text('Completed Leads Analytics'),
      appbaractions: [
        IconButton(
          icon: const Icon(Icons.filter_list),
          tooltip: 'Filter Leads',
          onPressed: _openFilterModal,
        ),
      ],
    );
  }

  Widget _buildBody() {
    if (isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (errorMessage != null) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(errorMessage!, style: const TextStyle(color: Colors.red)),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _fetchAnalytics,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    final totalLeads =
        summaryData.fold<int>(0, (sum, item) => sum + item.count);
    if (totalLeads == 0) {
      return const Center(
        child: Text('No attended leads found for selected filters.'),
      );
    }
    final double calculatedChartHeight =
        (employeeStats.length * 42.0 + 140.0).clamp(300.0, 3000.0);
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        children: [
          // DOUGHNUT CHART
          SfCircularChart(
            key: ValueKey(chartResetKey),
            title: ChartTitle(
              text: widget.type=="closed"? 'Total Attended Leads (Tap slice to drill down)': 'Total open Leads (Tap slice to drill down)',
            ),
            legend: const Legend(
              isVisible: true,
              position: LegendPosition.bottom,
            ),
            annotations: <CircularChartAnnotation>[
              CircularChartAnnotation(
                widget: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _explodeIdx != null
                          ? summaryData[_explodeIdx!].label
                          : 'Total Leads',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                    Text(
                      _explodeIdx != null
                          ? '${summaryData[_explodeIdx!].count}'
                          : '${summaryData.fold<int>(0, (sum, item) => sum + item.count)}',
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ],
            series: <CircularSeries>[
              DoughnutSeries<SummaryItem, String>(
                dataSource: summaryData.where((e) => e.count>0).toList(),
                xValueMapper: (d, _) => d.label,
                yValueMapper: (d, _) => d.count,
                explode: true,
                explodeIndex: _explodeIdx,
                explodeGesture: ActivationMode.singleTap,
                dataLabelSettings: const DataLabelSettings(isVisible: true),
                onPointTap: (ChartPointDetails args) {
                  final tappedKey = summaryData[args.pointIndex!].key;
                  // print(tappedKey)
                  setState(() {
                    selectedCategory =
                        (selectedCategory == tappedKey) ? null : tappedKey;
                    _explodeIdx = (_explodeIdx == args.pointIndex)
                        ? null
                        : args.pointIndex;
                  });
                },
                pointColorMapper: (datum, index) {
                  switch (datum.key.toLowerCase()) {
                    case "installations":
                      return Colors.orange[700];
                    case "service":
                      return Colors.yellow;
                    case "complaints":
                      return Colors.green[400];
                    default:
                      return Colors.white;
                  }
                },
              ),
            ],
          ),

          const Divider(height: 24),

          // BAR CHART (Stacked when collapsed, Single Category when exploded)
          SizedBox(
            height: calculatedChartHeight,
            child: SfCartesianChart(
              title: ChartTitle(
                text: selectedCategory == null
                    ? 'Employee Breakdown (All Lead Types)'
                    : 'Employee Breakdown (${selectedCategory!.toUpperCase()})',
              ),
              primaryXAxis: const CategoryAxis(
                interval:
                    1, // ✅ Forces Syncfusion to show EVERY employee name (no skipping)
                labelRotation: 0, // ✅ Keeps names horizontal and readable
                isInversed:
                    true, // Optional: puts highest-count employee at the top
                maximumLabelWidth:
                    110, // Prevents long names from shrinking the bars
                labelIntersectAction: AxisLabelIntersectAction.multipleRows,
                majorGridLines: MajorGridLines(width: 0),
              ),
              primaryYAxis: NumericAxis(
                title: const AxisTitle(text: 'Leads Attended'),
                minimum: 0,
                decimalPlaces: 0,
                // desiredIntervals: 4,
                interval: selectedCategory == null ? 100 : null,
                rangePadding: ChartRangePadding.additional,
                majorGridLines: const MajorGridLines(width: 0.5),
              ),
              legend: Legend(
                isVisible: true,
                position: LegendPosition.bottom,
              ),
              tooltipBehavior: TooltipBehavior(
                enable: true,
                builder: (dynamic data, dynamic point, dynamic series,
                    int pointIndex, int seriesIndex) {
                  if (series.name == 'Total') return const SizedBox.shrink();
                  final emp = data as EmployeeStat;
                  return Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black87,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      '${emp.name}\n${series.name}: ${point.y} (Total: ${emp.total})',
                      style: const TextStyle(color: Colors.white, fontSize: 12),
                    ),
                  );
                },
              ),
              // annotations: selectedCategory == null
              //     ? employeeStats.where((element) => element.total > 0).map((d) {
              //         return CartesianChartAnnotation(
              //             widget: Padding(
              //               padding: EdgeInsetsGeometry.only(left: 0),
              //               child: Text(
              //                 d.total.toString(),
              //                 style: TextStyle(
              //                     fontSize: 12, fontWeight: FontWeight.bold),
              //               ),
              //             ),
              //             x: d.name,
              //             y: d.total.toString(),
              //             horizontalAlignment: ChartAlignment.far,
              //             verticalAlignment: ChartAlignment.center);
              //       }).toList()
              //     : null,
              series: _buildCartesianSeries(),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  List<CartesianSeries<EmployeeStat, String>> _buildCartesianSeries() {
    if (selectedCategory == null) {
      return [
        StackedBarSeries<EmployeeStat, String>(
          color: Colors.orange[700],
          name: 'Installations',
          dataSource: employeeStats,
          xValueMapper: (emp, _) => emp.name,
          yValueMapper: (emp, _) => emp.installations,
        ),
        StackedBarSeries<EmployeeStat, String>(
          color: Colors.yellow,
          name: 'Service',
          dataSource: employeeStats,
          xValueMapper: (emp, _) => emp.name,
          yValueMapper: (emp, _) => emp.service,
        ),
        StackedBarSeries<EmployeeStat, String>(
          color: Colors.green[400],
          name: 'Complaints',
          dataSource: employeeStats,
          xValueMapper: (emp, _) => emp.name,
          yValueMapper: (emp, _) => emp.complaints,
        ),
        StackedBarSeries<EmployeeStat, String>(
          color: Colors.white,
          name: 'New Leads',
          dataSource: employeeStats,
          xValueMapper: (emp, _) => emp.name,
          yValueMapper: (emp, _) => emp.newlead,
          dataLabelSettings: DataLabelSettings(
              // isVisible: true,
              // showCumulativeValues: true,
              // offset: Offset(22, 0),

              // labelIntersectAction: LabelIntersectAction.none,
              labelAlignment: ChartDataLabelAlignment.outer),
        ),
        ScatterSeries<EmployeeStat, String>(
          name: 'Total',
          isVisibleInLegend: false,
          color: Colors.transparent,
          markerSettings: const MarkerSettings(isVisible: false),
          dataSource: employeeStats,
          xValueMapper: (emp, _) => emp.name,
          yValueMapper: (emp, _) => emp.total,
          dataLabelSettings: DataLabelSettings(
            isVisible: true,
            labelAlignment: ChartDataLabelAlignment.outer,
            labelIntersectAction: LabelIntersectAction.none,
            // offset: const Offset(16, 0), // Shifts text cleanly past the right edge of the bar
            builder: (
              dynamic data,
              dynamic point,
              dynamic series,
              int pointIndex,
              int seriesIndex,
            ) {
              final emp = data as EmployeeStat;
              if (emp.total <= 0) return const SizedBox.shrink();
              return Text(
                '${emp.total}',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              );
            },
          ),
        ),
      ];
    }

    final filteredStats = employeeStats
        .where((emp) => emp.getCountByCategory(selectedCategory!) > 0)
        .toList();

    return [
      BarSeries<EmployeeStat, String>(
        color: _getCategoryColor(selectedCategory!),
        name: selectedCategory!.toUpperCase(),
        dataSource: filteredStats,
        xValueMapper: (emp, _) => emp.name,
        yValueMapper: (emp, _) => emp.getCountByCategory(selectedCategory!),
        dataLabelSettings: const DataLabelSettings(
          isVisible: true,
          labelIntersectAction: LabelIntersectAction.none,
          labelAlignment: ChartDataLabelAlignment.outer,
          textStyle: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
      ),
    ];
  }
}
