import 'package:flutter/material.dart';
import '../../models/order_model.dart';
import '../../models/user_model.dart';
import '../../services/order_service.dart';
import '../../services/settings_service.dart';
import '../../services/auth_service.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  final OrderService _orderService = OrderService();
  final SettingsService _settingsService = SettingsService();
  final AuthService _authService = AuthService();
  
  String _selectedView = 'Día'; // Día, Semana, Mes, Personalizado
  DateTime? _selectedPeriod;
  String _ruc = '20123456789'; // Default RUC
  
  // Nuevos filtros avanzados
  DateTime? _customStartDate;
  DateTime? _customEndDate;
  String? _selectedWaiter; // null = todos
  String _selectedStatus = 'paid'; // 'paid', 'all', 'pending', 'completed'
  bool _showAdvancedFilters = false;

  Future<List<OrderModel>>? _ordersFuture;

  @override
  void initState() {
    super.initState();
    _loadSettings();
    _fetchOrders();
  }

  void _fetchOrders() {
    _ordersFuture = _selectedStatus == 'paid'
        ? _orderService.getPaidOrdersOnce()
        : _orderService.getAllOrdersOnce();
  }

  void _loadSettings() async {
    final settings = await _settingsService.getSettings();
    if (mounted) {
      setState(() {
        _ruc = settings['ruc'] ?? '20123456789';
      });
    }
  }

  String _formatDateTime(DateTime date) {
    return "${date.day}/${date.month} ${date.hour.toString().padLeft(2,'0')}:${date.minute.toString().padLeft(2,'0')}";
  }
  
  String _formatDateOnly(DateTime date) {
    return "${date.day}/${date.month}/${date.year}";
  }

  bool _isSameDay(DateTime d1, DateTime d2) {
    return d1.year == d2.year && d1.month == d2.month && d1.day == d2.day;
  }

  DateTime _getMonday(DateTime date) {
    return date.subtract(Duration(days: date.weekday - 1));
  }

  bool _isSameWeek(DateTime d1, DateTime d2) {
    final monday1 = _getMonday(d1);
    final monday2 = _getMonday(d2);
    return _isSameDay(monday1, monday2);
  }

  bool _isSameMonth(DateTime d1, DateTime d2) {
    return d1.year == d2.year && d1.month == d2.month;
  }
  
  // Filtrar órdenes según criterios avanzados
  List<OrderModel> _filterOrders(List<OrderModel> orders) {
    return orders.where((order) {
      // Filtro por estado
      if (_selectedStatus == 'paid' && order.status != 'paid') return false;
      if (_selectedStatus == 'pending' && order.status != 'pending') return false;
      if (_selectedStatus == 'completed' && order.status != 'completed') return false;
      
      // Filtro por mozo
      if (_selectedWaiter != null && order.waiterName != _selectedWaiter) return false;
      
      // Filtro por rango de fechas personalizado
      if (_customStartDate != null && order.timestamp.isBefore(_customStartDate!)) return false;
      if (_customEndDate != null && order.timestamp.isAfter(_customEndDate!.add(const Duration(days: 1)))) return false;
      
      return true;
    }).toList();
  }
  
  Future<void> _selectCustomDateRange() async {
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: _customStartDate != null && _customEndDate != null
          ? DateTimeRange(start: _customStartDate!, end: _customEndDate!)
          : null,
    );
    
    if (picked != null) {
      setState(() {
        _customStartDate = picked.start;
        _customEndDate = picked.end;
        _selectedView = 'Personalizado';
        _selectedPeriod = null;
      });
    }
  }

  void _showTicketDialog(BuildContext context, OrderModel order) {
    final theme = Theme.of(context);
    showDialog(
      context: context,
      builder: (context) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(0)),
        backgroundColor: theme.cardColor,
        child: Container(
          padding: const EdgeInsets.all(20),
          width: 300,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Icon(Icons.restaurant, size: 40, color: theme.iconTheme.color),
              const SizedBox(height: 10),
              const Text("RESTAURANTE JyD", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              Text("RUC: $_ruc", style: TextStyle(fontSize: 12, color: theme.textTheme.bodySmall?.color)),
              const Divider(thickness: 2),
              
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text("MESA: ${order.tableNumber}", style: const TextStyle(fontWeight: FontWeight.bold)),
                Text("MOZO: ${order.waiterName}"),
              ]),
              Text(_formatDateTime(order.timestamp), style: TextStyle(fontSize: 12, color: theme.textTheme.bodySmall?.color)),
              const SizedBox(height: 15),

              ...order.items.map((item) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 2),
                child: Row(
                  children: [
                    Text("${item.quantity}", style: const TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(width: 10),
                    Expanded(child: Text(item.name, overflow: TextOverflow.ellipsis)),
                    Text(
                      (item.priceAtMoment * item.quantity).toStringAsFixed(2),
                      style: const TextStyle(fontFamily: 'Courier'),
                    ),
                  ],
                ),
              )),
              
              const Divider(thickness: 2),
              
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("TOTAL", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
                  Text("S/ ${order.totalPrice.toStringAsFixed(2)}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20)),
                ],
              ),
              
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.black, foregroundColor: Colors.white),
                  onPressed: () => Navigator.pop(context),
                  child: const Text("CERRAR"),
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reportes'),
        actions: [
          IconButton(
            icon: Icon(_showAdvancedFilters ? Icons.filter_list_off : Icons.filter_list),
            tooltip: 'Filtros Avanzados',
            onPressed: () => setState(() => _showAdvancedFilters = !_showAdvancedFilters),
          ),
        ],
      ),
      body: Column(
        children: [
          // Selector de vista
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                ChoiceChip(
                  label: const Text('Día'),
                  selected: _selectedView == 'Día',
                  onSelected: (val) => setState(() {
                    _selectedView = 'Día';
                    _selectedPeriod = null;
                    _customStartDate = null;
                    _customEndDate = null;
                  }),
                  selectedColor: Colors.orange,
                ),
                const SizedBox(width: 10),
                ChoiceChip(
                  label: const Text('Semana'),
                  selected: _selectedView == 'Semana',
                  onSelected: (val) => setState(() {
                    _selectedView = 'Semana';
                    _selectedPeriod = null;
                    _customStartDate = null;
                    _customEndDate = null;
                  }),
                  selectedColor: Colors.orange,
                ),
                const SizedBox(width: 10),
                ChoiceChip(
                  label: const Text('Mes'),
                  selected: _selectedView == 'Mes',
                  onSelected: (val) => setState(() {
                    _selectedView = 'Mes';
                    _selectedPeriod = null;
                    _customStartDate = null;
                    _customEndDate = null;
                  }),
                  selectedColor: Colors.orange,
                ),
                const SizedBox(width: 10),
                ChoiceChip(
                  label: const Text('Personalizado'),
                  selected: _selectedView == 'Personalizado',
                  onSelected: (val) => _selectCustomDateRange(),
                  selectedColor: Colors.purple,
                ),
              ],
            ),
          ),
          
          // Filtros avanzados (expandible)
          if (_showAdvancedFilters)
            Container(
              padding: const EdgeInsets.all(16),
              color: Theme.of(context).brightness == Brightness.dark 
                  ? Colors.grey[900] 
                  : Colors.grey[100],
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Filtros Avanzados', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Theme.of(context).textTheme.bodyLarge?.color)),
                  const SizedBox(height: 10),
                  
                  // Filtro por estado
                  Wrap(
                    spacing: 8,
                    children: [
                      FilterChip(
                        label: const Text('Solo Pagadas'),
                        selected: _selectedStatus == 'paid',
                        onSelected: (val) {
                          setState(() {
                            _selectedStatus = 'paid';
                            _fetchOrders();
                          });
                        },
                      ),
                      FilterChip(
                        label: const Text('Todas'),
                        selected: _selectedStatus == 'all',
                        onSelected: (val) {
                          setState(() {
                            _selectedStatus = 'all';
                            _fetchOrders();
                          });
                        },
                      ),
                      FilterChip(
                        label: const Text('Pendientes'),
                        selected: _selectedStatus == 'pending',
                        onSelected: (val) {
                          setState(() {
                            _selectedStatus = 'pending';
                            _fetchOrders();
                          });
                        },
                      ),
                      FilterChip(
                        label: const Text('Completadas'),
                        selected: _selectedStatus == 'completed',
                        onSelected: (val) {
                          setState(() {
                            _selectedStatus = 'completed';
                            _fetchOrders();
                          });
                        },
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 10),
                  
                  // Filtro por mozo
                  StreamBuilder<List<UserModel>>(
                    stream: _authService.getEmployees(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) return const SizedBox.shrink();
                      final waiters = snapshot.data!.where((u) => u.permissions.contains('take_order')).toList();
                      
                      return DropdownButtonFormField<String?>(
                        value: _selectedWaiter,
                        dropdownColor: Theme.of(context).cardColor,
                        decoration: InputDecoration(
                          labelText: 'Filtrar por Mozo',
                          labelStyle: TextStyle(color: Theme.of(context).textTheme.bodyMedium?.color),
                          border: OutlineInputBorder(),
                        ),
                        items: [
                          DropdownMenuItem<String?>(
                            value: null,
                            child: Text('Todos los mozos', style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color)),
                          ),
                          ...waiters.map((w) => DropdownMenuItem<String?>(
                            value: w.name,
                            child: Text(w.name, style: TextStyle(color: Theme.of(context).textTheme.bodyLarge?.color)),
                          )),
                        ],
                        onChanged: (val) => setState(() => _selectedWaiter = val),
                      );
                    },
                  ),
                  
                  const SizedBox(height: 10),
                  
                  // Mostrar rango de fechas personalizado si está seleccionado
                  if (_customStartDate != null && _customEndDate != null)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(12.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Desde: ${_formatDateOnly(_customStartDate!)}'),
                            const Icon(Icons.arrow_forward),
                            Text('Hasta: ${_formatDateOnly(_customEndDate!)}'),
                            IconButton(
                              icon: const Icon(Icons.close),
                              onPressed: () => setState(() {
                                _customStartDate = null;
                                _customEndDate = null;
                                _selectedView = 'Día';
                              }),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          
          Expanded(
            child: FutureBuilder<List<OrderModel>>(
              future: _ordersFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return const Center(child: Text('Error al cargar los reportes'));
                }
                if (!snapshot.hasData) {
                  return const Center(child: Text('No hay datos disponibles'));
                }
                
                var allOrders = _filterOrders(snapshot.data!);
                if (allOrders.isEmpty) return const Center(child: Text('No hay órdenes con los filtros seleccionados'));

                if (_selectedView == 'Personalizado' && _customStartDate != null && _customEndDate != null) {
                  return _buildCustomRangeView(allOrders);
                } else if (_selectedView == 'Día') {
                  return _buildDailyView(allOrders);
                } else if (_selectedView == 'Semana') {
                  return _buildWeeklyView(allOrders);
                } else {
                  return _buildMonthlyView(allOrders);
                }
              },
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildCustomRangeView(List<OrderModel> orders) {
    final totalSales = orders.fold<double>(0, (sum, o) => sum + o.totalPrice);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildStatCard('Total Ventas', 'S/ ${totalSales.toStringAsFixed(2)}', Icons.attach_money, Colors.green),
                    _buildStatCard('Órdenes', '${orders.length}', Icons.receipt, Colors.blue),
                  ],
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        _buildPeriodDetails(orders, showTickets: true),
      ],
    );
  }

  Widget _buildDailyView(List<OrderModel> allOrders) {
    final now = DateTime.now();
    final days = List.generate(7, (index) => DateTime(now.year, now.month, now.day).subtract(Duration(days: index)));
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: days.length,
      itemBuilder: (context, index) {
        final day = days[index];
        final dayOrders = allOrders.where((o) => _isSameDay(o.timestamp, day)).toList();
        
        if (dayOrders.isEmpty) return const SizedBox.shrink();
        
        final totalSales = dayOrders.fold<double>(0, (sum, o) => sum + o.totalPrice);
        final isSelected = _selectedPeriod != null && _isSameDay(_selectedPeriod!, day);
        final isToday = _isSameDay(day, now);
        
        return Card(
          color: isSelected ? (isDark ? Colors.orange.withOpacity(0.2) : Colors.orange[50]) : null,
          child: Column(
            children: [
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: isToday ? Colors.orange : Colors.blue,
                  child: Text('${day.day}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ),
                title: Text(isToday ? 'HOY' : _formatDateOnly(day), style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text('${dayOrders.length} órdenes'),
                trailing: Text('S/ ${totalSales.toStringAsFixed(2)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green)),
                onTap: () => setState(() => _selectedPeriod = isSelected ? null : day),
              ),
              if (isSelected) _buildDayDetails(dayOrders),
            ],
          ),
        );
      },
    );
  }

  Widget _buildWeeklyView(List<OrderModel> allOrders) {
    final now = DateTime.now();
    final currentMonday = _getMonday(now);
    final weeks = List.generate(5, (index) => currentMonday.subtract(Duration(days: 7 * index)));
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: weeks.length,
      itemBuilder: (context, index) {
        final weekStart = weeks[index];
        final weekEnd = weekStart.add(const Duration(days: 6));
        final weekOrders = allOrders.where((o) => _isSameWeek(o.timestamp, weekStart)).toList();
        
        if (weekOrders.isEmpty) return const SizedBox.shrink();
        
        final totalSales = weekOrders.fold<double>(0, (sum, o) => sum + o.totalPrice);
        final isSelected = _selectedPeriod != null && _isSameWeek(_selectedPeriod!, weekStart);
        final isCurrentWeek = _isSameWeek(weekStart, now);
        
        return Card(
          color: isSelected ? (isDark ? Colors.orange.withOpacity(0.2) : Colors.orange[50]) : null,
          child: Column(
            children: [
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: isCurrentWeek ? Colors.orange : Colors.blue,
                  child: const Icon(Icons.date_range, color: Colors.white),
                ),
                title: Text(
                  isCurrentWeek ? 'ESTA SEMANA' : 'Semana ${_formatDateOnly(weekStart)} - ${_formatDateOnly(weekEnd)}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text('${weekOrders.length} órdenes'),
                trailing: Text('S/ ${totalSales.toStringAsFixed(2)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green)),
                onTap: () => setState(() => _selectedPeriod = isSelected ? null : weekStart),
              ),
              if (isSelected) _buildPeriodDetails(weekOrders),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMonthlyView(List<OrderModel> allOrders) {
    final now = DateTime.now();
    final months = List.generate(12, (index) {
      final month = now.month - index;
      final year = now.year + (month <= 0 ? -1 : 0);
      return DateTime(year, month <= 0 ? month + 12 : month, 1);
    });
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: months.length,
      itemBuilder: (context, index) {
        final month = months[index];
        final monthOrders = allOrders.where((o) => _isSameMonth(o.timestamp, month)).toList();
        
        if (monthOrders.isEmpty) return const SizedBox.shrink();
        
        final totalSales = monthOrders.fold<double>(0, (sum, o) => sum + o.totalPrice);
        final isSelected = _selectedPeriod != null && _isSameMonth(_selectedPeriod!, month);
        final isCurrentMonth = _isSameMonth(month, now);
        
        final monthNames = ['Ene', 'Feb', 'Mar', 'Abr', 'May', 'Jun', 'Jul', 'Ago', 'Sep', 'Oct', 'Nov', 'Dic'];
        
        return Card(
          color: isSelected ? (isDark ? Colors.orange.withOpacity(0.2) : Colors.orange[50]) : null,
          child: Column(
            children: [
              ListTile(
                leading: CircleAvatar(
                  backgroundColor: isCurrentMonth ? Colors.orange : Colors.blue,
                  child: const Icon(Icons.calendar_today, color: Colors.white),
                ),
                title: Text(
                  isCurrentMonth ? 'ESTE MES' : '${monthNames[month.month - 1]} ${month.year}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text('${monthOrders.length} órdenes'),
                trailing: Text('S/ ${totalSales.toStringAsFixed(2)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.green)),
                onTap: () => setState(() => _selectedPeriod = isSelected ? null : month),
              ),
              if (isSelected) _buildPeriodDetails(monthOrders),
            ],
          ),
        );
      },
    );
  }

  Widget _buildDayDetails(List<OrderModel> orders) {
    return _buildPeriodDetails(orders, showTickets: true);
  }

  Widget _buildPeriodDetails(List<OrderModel> orders, {bool showTickets = false}) {
    final totalSales = orders.fold<double>(0, (sum, o) => sum + o.totalPrice);
    final productStats = <String, int>{};
    
    for (var order in orders) {
      for (var item in order.items) {
        productStats[item.name] = (productStats[item.name] ?? 0) + item.quantity;
      }
    }
    
    final sortedProducts = productStats.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.all(16),
      color: isDark ? Colors.black12 : Colors.grey[50],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Estadísticas
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildStatCard('Total Ventas', 'S/ ${totalSales.toStringAsFixed(2)}', Icons.attach_money, Colors.green),
              _buildStatCard('Órdenes', '${orders.length}', Icons.receipt, Colors.blue),
            ],
          ),
          
          const SizedBox(height: 16),
          
          // Top productos
          Text('Platos más vendidos', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: theme.textTheme.bodyLarge?.color)),
          const SizedBox(height: 8),
          ...sortedProducts.take(5).map((entry) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(child: Text(entry.key, style: TextStyle(color: theme.textTheme.bodyMedium?.color))),
                Text('${entry.value} unidades', style: const TextStyle(fontWeight: FontWeight.bold)),
              ],
            ),
          )),
          
          // Tickets individuales
          if (showTickets) ...[
            const SizedBox(height: 16),
            Text('Tickets', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: theme.textTheme.bodyLarge?.color)),
            const SizedBox(height: 8),
            ...orders.map((order) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                dense: true,
                leading: CircleAvatar(child: Text('${order.tableNumber}')),
                title: Text('Mesa ${order.tableNumber} - ${order.waiterName}'),
                subtitle: Text(_formatDateTime(order.timestamp)),
                trailing: Text('S/ ${order.totalPrice.toStringAsFixed(2)}', style: const TextStyle(fontWeight: FontWeight.bold)),
                onTap: () => _showTicketDialog(context, order),
              ),
            )),
          ],
        ],
      ),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon, Color color) {
    final theme = Theme.of(context);
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Icon(icon, color: color, size: 32),
              const SizedBox(height: 8),
              Text(label, style: TextStyle(fontSize: 12, color: theme.textTheme.bodySmall?.color)),
              const SizedBox(height: 4),
              Text(value, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
            ],
          ),
        ),
      ),
    );
  }
}