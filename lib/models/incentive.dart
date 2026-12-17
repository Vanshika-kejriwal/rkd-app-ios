import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_datagrid/datagrid.dart';

class EmployeeIncentive {
  final String name;
  final int service;
  final int complains;
  final Map<String, dynamic> serviceByCategory;
  final Map<String, dynamic> complainsByCategory;
  final double totalServiceIncentive;
  final double totalComplainIncentive;
  final int totalAmcCount;
  final int projectRegCount;
  final int siteInfoCount;
  final double totalAmcIncentive;
  final double projectRegistration;
  final double siteInformation;
  final double totalIncentive;

  EmployeeIncentive({
    required this.name,
    required this.service,
    required this.complains,
    required this.serviceByCategory,
    required this.complainsByCategory,
    required this.totalServiceIncentive,
    required this.totalComplainIncentive,
    required this.totalAmcIncentive,
    required this.projectRegistration,
    required this.siteInformation,
    required this.totalIncentive,
    required this.totalAmcCount,
    required this.projectRegCount,
    required this.siteInfoCount,
  });

  static double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0.0;
  }

  factory EmployeeIncentive.fromJson(Map<String, dynamic> json) {
    return EmployeeIncentive(
      name: (json['employee_name'] ?? '').toString(),
      service: (json['service'] ?? 0) as int,
      complains: (json['complains'] ?? 0) as int,
      serviceByCategory: json['service_by_category'] ?? {},
      complainsByCategory: json['complains_by_category'] ?? {},
      totalServiceIncentive: _toDouble(json['total_service_incentive']),
      totalComplainIncentive: _toDouble(json['total_complain_incentive']),
      totalAmcIncentive: _toDouble(json['total_amc_incentive']),
      projectRegistration: _toDouble(json['project registration']),
      siteInformation: _toDouble(json['site information']),
      totalIncentive: _toDouble(json['total_incentive']),
      totalAmcCount: (json['total_amc_count'] ?? 0) as int,
      projectRegCount: (json['project_reg_count'] ?? 0) as int,
      siteInfoCount: (json['site_info_count'] ?? 0) as int,
    );
  }
}

class IncentiveDataSource extends DataGridSource {
  IncentiveDataSource({required List<EmployeeIncentive> stats}) {
    _rows = stats.map<DataGridRow>((stat) {
      return DataGridRow(cells: [
        DataGridCell<String>(columnName: 'employee', value: stat.name),
        DataGridCell<double>(
            columnName: 'service', value: stat.totalServiceIncentive),
        DataGridCell<double>(
            columnName: 'complain', value: stat.totalComplainIncentive),
        DataGridCell<double>(columnName: 'amc', value: stat.totalAmcIncentive),
        DataGridCell<double>(
            columnName: 'project', value: stat.projectRegistration),
        DataGridCell<double>(columnName: 'site', value: stat.siteInformation),
        DataGridCell<double>(columnName: 'total', value: stat.totalIncentive),
      ]);
    }).toList();
  }

  List<DataGridRow> _rows = [];
  final NumberFormat _currencyFmt = NumberFormat('#,##0.00');

  @override
  List<DataGridRow> get rows => _rows;

  @override
  DataGridRowAdapter buildRow(DataGridRow row) {
    return DataGridRowAdapter(
      cells: row.getCells().map<Widget>((cell) {
        final isNumeric = cell.value is num;
        final isTotalColumn = cell.columnName == 'total';

        return Container(
          alignment: isNumeric ? Alignment.centerRight : Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(
            isNumeric
                ? _currencyFmt.format((cell.value as num).toDouble())
                : cell.value.toString(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: isTotalColumn ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _CategoryRowMeta {
  final String label;
  final String jsonKey;

  const _CategoryRowMeta(this.label, this.jsonKey);
}

class CalcDrilldownTarget {
  final String employeeName;
  final String section; // "service" or "complain"
  final String
      bucket; // "free_service", "under_amc", "paid_basis", "missed_opportunity"
  final int count;

  const CalcDrilldownTarget({
    required this.employeeName,
    required this.section,
    required this.bucket,
    required this.count,
  });
}

class CalculationsheetDataSource extends DataGridSource {
  CalculationsheetDataSource({required List<EmployeeIncentive> stats}) {
    final builtRows = <DataGridRow>[];

    for (final stat in stats) {
      for (int i = 0; i < _categories.length; i++) {
        final category = _categories[i];
        final serviceCat =
            _extractCategory(stat.serviceByCategory, category.jsonKey);
        final complainCat =
            _extractCategory(stat.complainsByCategory, category.jsonKey);

        final int svcLeads = _toInt(serviceCat['count']);
        final double svcInc = _toDouble(serviceCat['amount']);

        final int cmpLeads = _toInt(complainCat['count']);
        final double cmpInc = _toDouble(complainCat['amount']);

        final bool isFirstInGroup = i == 0;

        final row = DataGridRow(cells: [
          DataGridCell<String>(
            columnName: 'employee',
            value: isFirstInGroup ? stat.name : '',
          ),
          DataGridCell<String>(
            columnName: 'serviceType',
            value: category.label,
          ),
          DataGridCell<int>(
            columnName: 'serviceLeads',
            value: svcLeads,
          ),
          DataGridCell<double>(
            columnName: 'serviceIncentive',
            value: svcInc,
          ),
          DataGridCell<String>(
            columnName: 'complainType',
            value: category.label,
          ),
          DataGridCell<int>(
            columnName: 'complainLeads',
            value: cmpLeads,
          ),
          DataGridCell<double>(
            columnName: 'complainIncentive',
            value: cmpInc,
          ),
          // AMC
          DataGridCell<int>(
            columnName: 'amcCount',
            value: isFirstInGroup ? stat.totalAmcCount : 0,
          ),
          DataGridCell<double>(
            columnName: 'amcIncentive',
            value: isFirstInGroup ? stat.totalAmcIncentive : 0.0,
          ),
          // Proj Reg
          DataGridCell<int>(
            columnName: 'projRegCount',
            value: isFirstInGroup ? stat.projectRegCount : 0,
          ),
          DataGridCell<double>(
            columnName: 'projRegIncentive',
            value: isFirstInGroup ? stat.projectRegistration : 0.0,
          ),
          // Site Info
          DataGridCell<int>(
            columnName: 'siteInfoCount',
            value: isFirstInGroup ? stat.siteInfoCount : 0,
          ),
          DataGridCell<double>(
            columnName: 'siteInfoIncentive',
            value: isFirstInGroup ? stat.siteInformation : 0.0,
          ),
        ]);

        builtRows.add(row);
        _isLastInGroup[row] = i == _categories.length - 1;
        _rowTargets[row] = {
          'serviceLeads': CalcDrilldownTarget(
            employeeName: stat.name,
            section: 'service',
            bucket: category.jsonKey,
            count: svcLeads,
          ),
          'complainLeads': CalcDrilldownTarget(
            employeeName: stat.name,
            section: 'complain',
            bucket: category.jsonKey,
            count: cmpLeads,
          ),
          if (isFirstInGroup) ...{
            'amcCount': CalcDrilldownTarget(
              employeeName: stat.name,
              section: 'amc',
              bucket: '',
              count: stat.totalAmcCount,
            ),
            'projRegCount': CalcDrilldownTarget(
              employeeName: stat.name,
              section: 'project_registration',
              bucket: '',
              count: stat.projectRegCount,
            ),
            'siteInfoCount': CalcDrilldownTarget(
              employeeName: stat.name,
              section: 'site_information',
              bucket: '',
              count: stat.siteInfoCount,
            ),
          },
        };
      }
    }

    _rows = builtRows;
  }

  static const List<_CategoryRowMeta> _categories = [
    _CategoryRowMeta('Free', 'free_service'),
    _CategoryRowMeta('AMC', 'under_amc'),
    _CategoryRowMeta('Paid', 'paid_basis'),
    _CategoryRowMeta('Missed', 'missed_opportunity'),
  ];

  static const Set<String> _countColumns = {
    'serviceLeads',
    'complainLeads',
    'amcCount',
    'projRegCount',
    'siteInfoCount',
  };

  static const Set<String> _amountColumns = {
    'serviceIncentive',
    'complainIncentive',
    'amcIncentive',
    'projRegIncentive',
    'siteInfoIncentive',
  };

  List<DataGridRow> _rows = [];
  final Map<DataGridRow, bool> _isLastInGroup = {};
  final Map<DataGridRow, Map<String, CalcDrilldownTarget>> _rowTargets = {};
  final NumberFormat _currencyFmt = NumberFormat('#,##0.00');

  CalcDrilldownTarget? targetForRowIndex(int dataRowIndex, String columnName) {
    if (dataRowIndex < 0 || dataRowIndex >= _rows.length) return null;
    final row = _rows[dataRowIndex];
    return _rowTargets[row]?[columnName];
  }

  static Map<String, dynamic> _extractCategory(
    Map<String, dynamic> parent,
    String key,
  ) {
    final value = parent[key];
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return const {};
  }

  static int _toInt(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString()) ?? 0;
  }

  static double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0.0;
  }

  @override
  List<DataGridRow> get rows => _rows;

  @override
  DataGridRowAdapter buildRow(DataGridRow row) {
    final isGroupEnd = _isLastInGroup[row] ?? false;

    return DataGridRowAdapter(
      cells: row.getCells().map<Widget>((cell) {
        final col = cell.columnName;
        final isEmployee = col == 'employee';
        final isLeads = col == 'serviceLeads' || col == 'complainLeads';
        final isAmc = col == 'amcCount';
        final isProjReg = col == 'projRegCount';
        final isSiteInfo = col == 'siteInfoCount';
        final isCount = _countColumns.contains(col);
        final isAmount = _amountColumns.contains(col);
        final hasRightDivider = isEmployee ||
            col == 'serviceIncentive' ||
            col == 'complainIncentive' ||
            col == 'amcIncentive' ||
            col == 'projRegIncentive' ||
            col == 'siteInfoIncentive';

        final int countVal = isCount ? ((cell.value as int?) ?? 0) : 0;
        final bool isClickable = (isLeads && countVal > 0) ||
            (isAmc && countVal > 0) ||
            (isProjReg && countVal > 0) || (isSiteInfo && countVal > 0);

        final String text;
        if (isCount) {
          text = countVal.toString();
        } else if (isAmount) {
          text = _currencyFmt.format((cell.value as double?) ?? 0.0);
        } else {
          text = cell.value.toString();
        }

        return Container(
          alignment: (isCount || isAmount)
              ? Alignment.centerRight
              : Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            border: Border(
              right: hasRightDivider
                  ? BorderSide(color: Colors.grey.shade400)
                  : BorderSide(color: Colors.grey.shade200),
              bottom: isGroupEnd
                  ? BorderSide(color: Colors.grey.shade500)
                  : BorderSide.none,
            ),
          ),
          child: Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: isClickable ? Colors.blue.shade700 : null,
              fontWeight: isEmployee
                  ? FontWeight.w600
                  : (isClickable ? FontWeight.w600 : FontWeight.normal),
              decoration:
                  isClickable ? TextDecoration.underline : TextDecoration.none,
              decorationColor: isClickable ? Colors.blue.shade700 : null,
            ),
          ),
        );
      }).toList(),
    );
  }
}

class LeadDrilldownDataSource extends DataGridSource {
  LeadDrilldownDataSource({
    required List leads,
  }) {
    _rows = leads.map<DataGridRow>((lead) {
      final leadId = (lead['lead_id'] ?? lead['leadid'] ?? '').toString();
      final customer =
          (lead['customer_name'] ?? lead['customer'] ?? '').toString();
      final product =
          (lead['product_type'] ?? lead['product'] ?? '').toString();
      final leadType = (lead['lead_type'] ?? '').toString();
      final bookingDate = DateFormat('dd/MM/yyyy h:mm a').format(
        DateTime.tryParse((lead['booking_date'] ?? '').toString()) ??
            DateTime(1970, 1, 1),
      );
      final checkoutDate = DateFormat('dd/MM/yyyy h:mm a').format(
        DateTime.tryParse((lead['checkout_date'] ?? '').toString()) ??
            DateTime(1970, 1, 1),
      );
      final amount = _parseDouble(lead['amount']);
      final incentive = _parseDouble(lead['incentive']);

      return DataGridRow(cells: [
        // DataGridCell<String>(columnName: 'leadId', value: leadId),
        DataGridCell<String>(columnName: 'customer', value: customer),
        DataGridCell<String>(columnName: 'product', value: product),
        DataGridCell<String>(columnName: 'leadType', value: leadType),
        DataGridCell<String>(columnName: 'bookingDate', value: bookingDate),
        DataGridCell<String>(columnName: 'checkoutDate', value: checkoutDate),
        DataGridCell<double>(columnName: 'amount', value: amount),
        DataGridCell<double>(columnName: 'incentive', value: incentive),
      ]);
    }).toList();
  }

  final NumberFormat _moneyFmt = NumberFormat('#,##0.00');
  List<DataGridRow> _rows = [];

  static double _parseDouble(dynamic val) {
    if (val == null) return 0.0;
    if (val is num) return val.toDouble();
    return double.tryParse(val.toString()) ?? 0.0;
  }

  @override
  List<DataGridRow> get rows => _rows;

  @override
  DataGridRowAdapter buildRow(DataGridRow row) {
    return DataGridRowAdapter(
      cells: row.getCells().map<Widget>((cell) {
        final isNumeric =
            cell.columnName == 'amount' || cell.columnName == 'incentive';

        return Container(
          alignment: isNumeric ? Alignment.centerRight : Alignment.centerLeft,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Text(
            isNumeric
                ? _moneyFmt.format((cell.value as num).toDouble())
                : (cell.value ?? '').toString(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        );
      }).toList(),
    );
  }
}
