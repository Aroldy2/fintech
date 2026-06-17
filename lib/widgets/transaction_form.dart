import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import 'package:intl/intl.dart';
import '../models/transaction.dart';
import '../services/data_service.dart';

class TransactionForm extends StatefulWidget {
  final VoidCallback onSuccess;
  TransactionForm({required this.onSuccess});

  @override
  _TransactionFormState createState() => _TransactionFormState();
}

class _TransactionFormState extends State<TransactionForm> {
  final _formKey = GlobalKey<FormState>();
  String? _type;
  String? _category;
  final _amountCtrl = TextEditingController();
  String _method = 'Espèces';
  final _descCtrl = TextEditingController();
  final _otherCtrl = TextEditingController();
  
  bool get _showOtherField => _category == 'Autre Revenu' || _category == 'Autre Dépense';

  final Map<String, List<String>> _categories = {
    'income': ['Vente Marchandises', 'Prestation de Service', 'Livraison', 'Remboursement', 'Autre Revenu'],
    'expense': ['Achat de Stock', 'Facture (SONABEL/ONEA)', 'Loyer', 'Carburant', 'Salaire', 'Transport', 'Autre Dépense'],
  };

  void _submit() async {
    if (_formKey.currentState!.validate() && (_showOtherField ? _otherCtrl.text.isNotEmpty : true)) {
      final now = DateTime.now();
      final service = Provider.of<DataService>(context, listen: false);
      
      final t = Transaction(
        id: Uuid().v4(),
        type: _type!,
        category: _category!,
        customCategory: _showOtherField ? _otherCtrl.text : null,
        amount: int.parse(_amountCtrl.text),
        method: _method,
        date: DateFormat('yyyy-MM-dd').format(now),
        time: DateFormat('HH:mm').format(now),
        desc: _descCtrl.text.isEmpty ? null : _descCtrl.text,
      );

      await service.addTransaction(t);
      
      // Reset
      _amountCtrl.clear();
      _descCtrl.clear();
      _otherCtrl.clear();
      setState(() {
        _type = null;
        _category = null;
      });
      
      widget.onSuccess();
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Opération enregistrée !"), backgroundColor: Colors.green));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)]),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Nouvelle Opération", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 15),
            DropdownButtonFormField<String>(
              hint: Text("Type de flux"),
              value: _type,
              items: [
                DropdownMenuItem(value: 'income', child: Text("Entrée d'argent (+)")),
                DropdownMenuItem(value: 'expense', child: Text("Sortie d'argent (-)")),
              ],
              onChanged: (v) => setState(() { _type = v; _category = null; }),
              decoration: InputDecoration(border: OutlineInputBorder()),
              validator: (v) => v == null ? "Requis" : null,
            ),
            SizedBox(height: 15),
            DropdownButtonFormField<String>(
              hint: Text("Catégorie"),
              value: _category,
              items: (_type != null ? _categories[_type]! : []).map((e) => DropdownMenuItem<String>(value: e, child: Text(e))).toList(),              onChanged: (v) => setState(() => _category = v),
              decoration: InputDecoration(border: OutlineInputBorder()),
              validator: (v) => v == null ? "Requis" : null,
            ),
            if (_showOtherField) ...[
              SizedBox(height: 15),
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(color: Colors.blue[50], border: Border.all(color: Colors.blue, style: BorderStyle.solid), borderRadius: BorderRadius.circular(8)),
                child: TextFormField(
                  controller: _otherCtrl,
                  decoration: InputDecoration(labelText: "Précisez la nature", border: InputBorder.none),
                  validator: (v) => v!.isEmpty ? "Requis" : null,
                ),
              ),
            ],
            SizedBox(height: 15),
            TextFormField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: "Montant (FCFA)", border: OutlineInputBorder()),
              validator: (v) => v!.isEmpty ? "Requis" : null,
            ),
            SizedBox(height: 15),
            DropdownButtonFormField<String>(
              value: _method,
              items: ['Espèces', 'Orange Money', 'Moov Money', 'Virement'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (v) => setState(() => _method = v!),
              decoration: InputDecoration(labelText: "Moyen de paiement", border: OutlineInputBorder()),
            ),
            SizedBox(height: 15),
            TextFormField(
              controller: _descCtrl,
              maxLines: 2,
              decoration: InputDecoration(labelText: "Description (Optionnel)", border: OutlineInputBorder()),
            ),
            SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue, foregroundColor: Colors.white),
                child: Text("Valider l'opération", style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
