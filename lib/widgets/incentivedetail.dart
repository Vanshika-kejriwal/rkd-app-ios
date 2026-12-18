import 'dart:convert';

import 'package:business_app/constants.dart';
import 'package:business_app/models/incentive.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:syncfusion_flutter_datagrid/datagrid.dart';

class LeadDrilldownDialog extends StatefulWidget {
  final String reportId;
  final String employeeName;
  final String section;
  final String bucket;

  const LeadDrilldownDialog({super.key, 
    required this.reportId,
    required this.employeeName,
    required this.section,
    required this.bucket,
  });

  @override
  State<LeadDrilldownDialog> createState() => _LeadDrilldownDialogState();
}

class _LeadDrilldownDialogState extends State<LeadDrilldownDialog> {
  bool _isLoading = true;
  String? _error;
  List _leads = [];

  @override
  void initState() {
    super.initState();
    _fetchDrilldownLeads();
  }

  Future<void> _fetchDrilldownLeads() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final uri = Uri.parse('$baseuri/api/employee_incentive_leads/').replace(
        queryParameters: {
          'report_id': widget.reportId,
          'employee': widget.employeeName,
          'section': widget.section,
          'bucket': widget.bucket,
        },
      );

      final response = await http.get(uri);
      if (response.statusCode != 200) {
        throw Exception('Failed to load leads (${response.statusCode})');
      }

      final decoded = jsonDecode(response.body);
      final rawList = decoded is Map<String, dynamic>
          ? (decoded['leads'] as List<dynamic>? ?? const [])
          : (decoded as List<dynamic>? ?? const []);

      final parsed = rawList
          .whereType()
          .map((e) => Map<String, dynamic>.from(e))
          .toList();

      if (!mounted) return;
      setState(() {
        _leads = parsed;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Widget _buildHeader(String text, {bool alignRight = false}) {
    return Container(
      alignment: alignRight ? Alignment.centerRight : Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const sectionLabels = {
      'service': 'Service',
      'complain': 'Complain',
      'amc': 'AMC',
      'project_registration': 'Project Registration',
      'site_information': 'Site Information',
    };

    const bucketLabels = {
      'free_service': 'Free Service',
      'under_amc': 'Under AMC',
      'paid_basis': 'Paid Basis',
      'missed_opportunity': 'Missed Opportunity',
    };

    final sectionKey = widget.section.toLowerCase();
    final sectionLabel = sectionLabels[sectionKey] ?? widget.section;
    final bucketLabel = bucketLabels[widget.bucket] ?? widget.bucket;

    final subtitle = bucketLabel.isNotEmpty
        ? '${widget.employeeName} • $sectionLabel • $bucketLabel'
        : '${widget.employeeName} • $sectionLabel';
    final bool isProjectOrSite =
    sectionKey == 'project_registration' || sectionKey == 'site_information';
    return AlertDialog(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Incentive Details', style: TextStyle(fontSize: 18)),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
      content: SizedBox(
        width: double.maxFinite,
        height: MediaQuery.of(context).size.height * 0.5,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(
                    child: Text(
                      _error!,
                      style:
                          TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  )
                : _leads.isEmpty
                    ? const Center(child: Text('No leads found'))
                    : SfDataGrid(
                        source: LeadDrilldownDataSource(leads: _leads),
                        rowHeight: 38,
                        headerRowHeight: 36,
                        
                        gridLinesVisibility: GridLinesVisibility.both,
                        headerGridLinesVisibility: GridLinesVisibility.both,
                        columns: [
                          // GridColumn(
                          //   columnName: 'leadId',
                          //   width: 95,
                          //   label: _buildHeader('Lead ID'),
                          // ),
                          GridColumn(
                            columnName: 'customer',
                            minimumWidth: 140,
                            columnWidthMode: ColumnWidthMode.auto,
                            label: _buildHeader('Customer'),
                          ),
                          GridColumn(
                            visible: !isProjectOrSite,
                            columnName: 'product',
                            width: 120,
                            label: _buildHeader('Product'),
                          ),
                          GridColumn(
                            visible: !isProjectOrSite,
                            columnName: 'leadType',
                            width: 95,
                            label: _buildHeader('Type'),
                          ),
                          GridColumn(
                            columnName: 'bookingDate',
                            width: 150,
                            label: _buildHeader('Booking Date'),
                          ),
                          GridColumn(
                            visible: !isProjectOrSite,
                            columnName: 'checkoutDate',
                            width: 150,
                            label: _buildHeader('Checkout Date'),
                          ),
                          GridColumn(
                            visible: !isProjectOrSite,
                            columnName: 'amount',
                            width: 105,
                            label: _buildHeader('Amount', alignRight: true),
                          ),
                          GridColumn(
                            columnName: 'incentive',
                            width: 105,
                            label: _buildHeader('Incentive', alignRight: true),
                          ),
                        ],
                      ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}