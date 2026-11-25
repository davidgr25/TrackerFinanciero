import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/theme_colors.dart';
import '../../data/models/transaction_model.dart';
import '../../providers/finance_provider.dart';
import 'transaction_amount_input.dart';

class AddTransactionSheet extends StatefulWidget {
  const AddTransactionSheet({super.key});

  @override
  State<AddTransactionSheet> createState() => _AddTransactionSheetState();
}

class _AddTransactionSheetState extends State<AddTransactionSheet> {
  TransactionType _selectedType = TransactionType.gasto;
  final TextEditingController _amountController = TextEditingController();
  final FocusNode _amountFocusNode = FocusNode();
  final TextEditingController _noteController = TextEditingController();

  String _selectedCategory = 'Alimentación';
  String _paymentMethod = 'Tarjeta de débito';
  DateTime _selectedDate = DateTime.now();
  bool _isRecurring = false;
  String _frequency = 'Único / Eventual';
  String _collectionDay = '';
  bool _autoRegister = false;
  bool _isNetAmount = true;
  bool _isSaving = false;
  String? _validationError;
  final TextEditingController _grossAmountController = TextEditingController();
  static const _amountInputFormatters = [CurrencyAmountInputFormatter()];

  final List<Map<String, dynamic>> _expenseCategories = const [
    {'name': 'Alimentación', 'icon': Icons.local_cafe_outlined},
    {'name': 'Transporte', 'icon': Icons.directions_car_outlined},
    {'name': 'Servicios', 'icon': Icons.bolt_outlined},
    {'name': 'Ocio', 'icon': Icons.play_circle_outline},
    {'name': 'Salud', 'icon': Icons.favorite_border},
    {'name': 'Educación', 'icon': Icons.menu_book_outlined},
    {'name': 'Compras', 'icon': Icons.shopping_bag_outlined},
    {'name': 'Otros', 'icon': Icons.more_horiz},
  ];
  final List<Map<String, dynamic>> _incomeCategories = const [
    {'name': 'Nómina / Sueldo', 'icon': Icons.account_balance_wallet_outlined},
    {'name': 'Freelance / Honorarios', 'icon': Icons.laptop_mac_outlined},
    {'name': 'Horas extras / Bonos', 'icon': Icons.workspace_premium_outlined},
    {'name': 'Rentas / Alquileres', 'icon': Icons.home_work_outlined},
    {'name': 'Inversiones / Rendimientos', 'icon': Icons.trending_up},
    {'name': 'Ventas', 'icon': Icons.sell_outlined},
    {
      'name': 'Préstamos / Devoluciones',
      'icon': Icons.assignment_return_outlined,
    },
    {'name': 'Otros ingresos', 'icon': Icons.more_horiz},
  ];

  @override
  void dispose() {
    _amountController.dispose();
    _amountFocusNode.dispose();
    _noteController.dispose();
    _grossAmountController.dispose();
    super.dispose();
  }

  Future<void> _saveMovement() async {
    if (_isSaving) return;
    final validationError = validateTransactionAmounts(
      amountText: _amountController.text,
      grossAmountText: _grossAmountController.text,
      isIncome: _selectedType == TransactionType.ingreso,
      isNetAmount: _isNetAmount,
    );
    if (validationError != null) {
      setState(() => _validationError = validationError);
      return;
    }
    setState(() => _validationError = null);

    final parsedAmount = parseCurrencyAmount(_amountController.text)!;
    final parsedGrossAmount =
        _selectedType == TransactionType.ingreso && !_isNetAmount
        ? parseCurrencyAmount(_grossAmountController.text)
        : null;
    final String title = _noteController.text.trim().isNotEmpty
        ? _noteController.text.trim()
        : _selectedCategory;

    setState(() => _isSaving = true);
    final bool success;
    try {
      success = await context.read<FinanceProvider>().addTransaction(
        title: title,
        amount: parsedAmount,
        type: _selectedType,
        category: _selectedCategory,
        paymentMethod: _paymentMethod,
        date: _selectedDate,
        isRecurring: _isRecurring,
        note: _noteController.text.trim(),
        frequency: _frequency,
        collectionDay: _isRecurring ? _collectionDay : '',
        autoRegister: _isRecurring && _autoRegister,
        isNetAmount: _isNetAmount,
        grossAmount: parsedGrossAmount,
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }

    if (mounted) {
      if (success) {
        Navigator.pop(context);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error al guardar en la base de datos')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.90,
      decoration: const BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Barra de cabecera con botón de cerrar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.close, color: AppColors.textPrimary),
                onPressed: () => Navigator.pop(context),
              ),
              const Text(
                'Nuevo movimiento',
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 48), // Balance visual
            ],
          ),
          const SizedBox(height: 16),

          // Selector Gasto / Ingreso
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() {
                      _selectedType = TransactionType.gasto;
                      _selectedCategory =
                          _expenseCategories.first['name'] as String;
                    }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: _selectedType == TransactionType.gasto
                            ? AppColors.mint
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'Gasto',
                        style: TextStyle(
                          color: _selectedType == TransactionType.gasto
                              ? AppColors.textOnMint
                              : AppColors.textSecondary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
                Expanded(
                  child: GestureDetector(
                    onTap: () => setState(() {
                      _selectedType = TransactionType.ingreso;
                      _selectedCategory =
                          _incomeCategories.first['name'] as String;
                    }),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: _selectedType == TransactionType.ingreso
                            ? AppColors.mint
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        'Ingreso',
                        style: TextStyle(
                          color: _selectedType == TransactionType.ingreso
                              ? AppColors.textOnMint
                              : AppColors.textSecondary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          if (_validationError != null) ...[
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.exceededBg,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppColors.exceeded.withValues(alpha: 0.5),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline,
                    color: AppColors.exceeded,
                    size: 20,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _validationError!,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // Contenedor del Monto
          Expanded(
            child: ListView(
              children: [
                GestureDetector(
                  key: const ValueKey('transaction-amount-card'),
                  behavior: HitTestBehavior.opaque,
                  onTap: () =>
                      FocusScope.of(context).requestFocus(_amountFocusNode),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      vertical: 16,
                      horizontal: 16,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'Monto',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 64,
                          child: Row(
                            children: [
                              const Text(
                                '\$',
                                style: TextStyle(
                                  color: AppColors.mint,
                                  fontSize: 32,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  key: const ValueKey(
                                    'transaction-amount-input',
                                  ),
                                  focusNode: _amountFocusNode,
                                  controller: _amountController,
                                  textAlign: TextAlign.center,
                                  onChanged: (_) {
                                    if (_validationError != null) {
                                      setState(() => _validationError = null);
                                    }
                                  },
                                  keyboardType:
                                      const TextInputType.numberWithOptions(
                                        decimal: true,
                                      ),
                                  inputFormatters: _amountInputFormatters,
                                  textInputAction: TextInputAction.next,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 36,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  decoration: const InputDecoration(
                                    border: InputBorder.none,
                                    isDense: true,
                                    contentPadding: EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Cuadrícula de Categorías
                Text(
                  _selectedType == TransactionType.ingreso
                      ? 'Fuente de ingreso'
                      : 'Categoría',
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 12),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 4,
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 0.85,
                  ),
                  itemCount:
                      (_selectedType == TransactionType.ingreso
                              ? _incomeCategories
                              : _expenseCategories)
                          .length,
                  itemBuilder: (context, index) {
                    final categories = _selectedType == TransactionType.ingreso
                        ? _incomeCategories
                        : _expenseCategories;
                    final cat = categories[index];
                    final isSelected = _selectedCategory == cat['name'];
                    return GestureDetector(
                      onTap: () => setState(
                        () => _selectedCategory = cat['name'] as String,
                      ),
                      child: Container(
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.mint
                                : AppColors.border,
                            width: isSelected ? 2 : 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            CircleAvatar(
                              radius: 20,
                              backgroundColor: isSelected
                                  ? AppColors.mint
                                  : AppColors.surfaceHigh,
                              child: Icon(
                                cat['icon'] as IconData,
                                color: isSelected
                                    ? AppColors.textOnMint
                                    : AppColors.textPrimary,
                                size: 20,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              cat['name'] as String,
                              style: TextStyle(
                                color: isSelected
                                    ? AppColors.mint
                                    : AppColors.textSecondary,
                                fontSize: 11,
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 16),

                if (_selectedType == TransactionType.ingreso) ...[
                  const Text(
                    'Frecuencia del cobro',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: _frequency,
                    dropdownColor: AppColors.surface,
                    decoration: const InputDecoration(
                      filled: true,
                      fillColor: AppColors.surface,
                      border: OutlineInputBorder(borderSide: BorderSide.none),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'Único / Eventual',
                        child: Text('Único / Eventual'),
                      ),
                      DropdownMenuItem(
                        value: 'Semanal',
                        child: Text('Semanal'),
                      ),
                      DropdownMenuItem(
                        value: 'Quincenal',
                        child: Text('Quincenal'),
                      ),
                      DropdownMenuItem(
                        value: 'Mensual',
                        child: Text('Mensual'),
                      ),
                    ],
                    onChanged: (value) =>
                        setState(() => _frequency = value ?? _frequency),
                  ),
                  const SizedBox(height: 10),
                ],

                // Selector de Fecha
                ListTile(
                  tileColor: AppColors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  leading: const Icon(
                    Icons.calendar_today,
                    color: AppColors.mint,
                  ),
                  title: const Text(
                    'Fecha',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  subtitle: Text(
                    '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right,
                    color: AppColors.textSecondary,
                  ),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: context,
                      initialDate: _selectedDate,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2030),
                    );
                    if (picked != null) setState(() => _selectedDate = picked);
                  },
                ),
                const SizedBox(height: 10),

                // Método de pago
                ListTile(
                  tileColor: AppColors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  leading: const Icon(Icons.credit_card, color: AppColors.mint),
                  title: Text(
                    _selectedType == TransactionType.ingreso
                        ? 'Cuenta de destino'
                        : 'Método de pago',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  subtitle: Text(
                    _paymentMethod,
                    style: const TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right,
                    color: AppColors.textSecondary,
                  ),
                  onTap: () {
                    setState(() {
                      _paymentMethod = _paymentMethod == 'Tarjeta de débito'
                          ? 'Efectivo'
                          : _paymentMethod == 'Efectivo'
                          ? 'Transferencia'
                          : 'Tarjeta de débito';
                    });
                  },
                ),
                const SizedBox(height: 10),

                if (_selectedType == TransactionType.ingreso) ...[
                  SwitchListTile(
                    tileColor: AppColors.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    secondary: const Icon(
                      Icons.receipt_long_outlined,
                      color: AppColors.mint,
                    ),
                    title: const Text(
                      'Monto neto recibido',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: const Text(
                      'Actívalo si ya descontaste impuestos o retenciones',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    value: _isNetAmount,
                    activeThumbColor: AppColors.mint,
                    onChanged: (value) => setState(() => _isNetAmount = value),
                  ),
                  if (!_isNetAmount)
                    Container(
                      margin: const EdgeInsets.only(top: 10),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: TextField(
                        controller: _grossAmountController,
                        onChanged: (_) {
                          if (_validationError != null) {
                            setState(() => _validationError = null);
                          }
                        },
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        inputFormatters: _amountInputFormatters,
                        style: const TextStyle(color: AppColors.textPrimary),
                        decoration: const InputDecoration(
                          labelText: 'Monto bruto antes de deducciones',
                          labelStyle: TextStyle(color: AppColors.textSecondary),
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                  const SizedBox(height: 10),
                ],

                // Nota
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: TextField(
                    controller: _noteController,
                    style: const TextStyle(color: AppColors.textPrimary),
                    decoration: const InputDecoration(
                      icon: Icon(Icons.notes, color: AppColors.mint),
                      labelText: 'Nota descriptiva (opcional)',
                      labelStyle: TextStyle(color: AppColors.textSecondary),
                      border: InputBorder.none,
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Switch de recurrencia
                SwitchListTile(
                  tileColor: AppColors.surface,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  secondary: const Icon(Icons.sync, color: AppColors.mint),
                  title: const Text(
                    'Movimiento recurrente',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 14,
                    ),
                  ),
                  subtitle: Text(
                    _selectedType == TransactionType.ingreso
                        ? (_isRecurring
                              ? 'Configura el día de cobro'
                              : 'Se registra una sola vez')
                        : 'Repetir cada mes',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                  value: _isRecurring,
                  activeThumbColor: AppColors.mint,
                  onChanged: (val) => setState(() => _isRecurring = val),
                ),
                if (_selectedType == TransactionType.ingreso &&
                    _isRecurring) ...[
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: _collectionDay.isEmpty
                        ? null
                        : _collectionDay,
                    hint: const Text(
                      'Día de cobro',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                    dropdownColor: AppColors.surface,
                    decoration: const InputDecoration(
                      filled: true,
                      fillColor: AppColors.surface,
                      border: OutlineInputBorder(borderSide: BorderSide.none),
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'Cada viernes',
                        child: Text('Cada viernes'),
                      ),
                      DropdownMenuItem(
                        value: 'Días 15 y 30',
                        child: Text('Días 15 y 30 de cada mes'),
                      ),
                      DropdownMenuItem(
                        value: 'Día 30',
                        child: Text('Día 30 de cada mes'),
                      ),
                      DropdownMenuItem(
                        value: 'Día 1',
                        child: Text('Día 1 de cada mes'),
                      ),
                    ],
                    onChanged: (value) =>
                        setState(() => _collectionDay = value ?? ''),
                  ),
                  SwitchListTile(
                    tileColor: AppColors.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    secondary: const Icon(
                      Icons.notifications_active_outlined,
                      color: AppColors.mint,
                    ),
                    title: const Text(
                      'Auto-registro',
                      style: TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: const Text(
                      'Registrar automáticamente este ingreso',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 12,
                      ),
                    ),
                    value: _autoRegister,
                    activeThumbColor: AppColors.mint,
                    onChanged: (value) => setState(() => _autoRegister = value),
                  ),
                ],
              ],
            ),
          ),

          // Botón Guardar
          ElevatedButton(
            onPressed: _isSaving ? null : _saveMovement,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.mint,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: _isSaving
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    _selectedType == TransactionType.gasto
                        ? 'Guardar gasto'
                        : 'Guardar ingreso',
                    style: const TextStyle(
                      color: AppColors.textOnMint,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
