import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_datagrid/datagrid.dart';

class EmployeeIncentive {
  final String name;
  final double totalServiceIncentive;
  final double totalComplainIncentive;
  final double totalAmcIncentive;
  final double projectRegistration;
  final double siteInformation;
  final double totalIncentive;

  EmployeeIncentive({
    required this.name,
    required this.totalServiceIncentive,
    required this.totalComplainIncentive,
    required this.totalAmcIncentive,
    required this.projectRegistration,
    required this.siteInformation,
    required this.totalIncentive,
  });

  static double _toDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString()) ?? 0.0;
  }

  factory EmployeeIncentive.fromJson(Map<String, dynamic> json) {
    return EmployeeIncentive(
      name: (json['employee_name'] ?? '').toString(),
      totalServiceIncentive: _toDouble(json['total_service_incentive']),
      totalComplainIncentive: _toDouble(json['total_complain_incentive']),
      totalAmcIncentive: _toDouble(json['total_amc_incentive']),
      projectRegistration: _toDouble(json['project registration']),
      siteInformation: _toDouble(json['site information']),
      totalIncentive: _toDouble(json['total_incentive']),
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
        DataGridCell<double>(
            columnName: 'amc', value: stat.totalAmcIncentive),
        DataGridCell<double>(
            columnName: 'project', value: stat.projectRegistration),
        DataGridCell<double>(
            columnName: 'site', value: stat.siteInformation),
        DataGridCell<double>(
            columnName: 'total', value: stat.totalIncentive),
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