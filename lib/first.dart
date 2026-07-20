import 'package:fileread/reader.dart';
import 'package:flutter/material.dart';

class Home extends StatelessWidget {
  const Home({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Optional: add background image
      body: Container(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/photos/download.png'), // Add your image
            fit: BoxFit.fill,
          ),
        ),
        child: Center(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // First Button
              _buildExcelButton(context, 'Simple Excel File'),
              const SizedBox(width: 20), // Space between buttons
              // Second Button
              _buildExcelButton(context, 'Pivot Excel File'),
            ],
          ),
        ),
      ),
    );
  }

  // Helper method to reduce repeated code
  Widget _buildExcelButton(BuildContext context, String text) {
    return Container(
      height: 100,
      width: 300,
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.9),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.black38),
      ),
      child: TextButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(builder: (context) => const ExcelDataScreen()),
          );
        },
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}
