import 'package:flutter/material.dart';
import '../widgets/section_header.dart';

class AboutPage extends StatelessWidget {
  const AboutPage({super.key});

  Widget _item(BuildContext context, IconData icon, String title, String body) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Card(
          child: ListTile(
            leading: Icon(icon, color: Theme.of(context).colorScheme.primary),
            title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(body),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Tentang')),
      body: ListView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 24), children: [
        _item(context, Icons.rice_bowl_rounded, 'Smart Rice Storage',
            'Aplikasi proyek IoT untuk memantau kondisi penyimpanan beras agar terhindar dari jamur akibat suhu dan kelembapan yang kurang baik.'),
        const SectionHeader('Sensor'),
        _item(context, Icons.thermostat, 'Suhu', 'Mengukur suhu dalam wadah (°C). Suhu tinggi mempercepat kerusakan beras.'),
        _item(context, Icons.water_drop_outlined, 'Kelembapan', 'Mengukur kelembapan relatif (%RH). Kelembapan tinggi memicu jamur.'),
        _item(context, Icons.scale_outlined, 'Berat', 'Memantau sisa beras (gram) untuk mengetahui stok cukup, menipis, atau habis.'),
        _item(context, Icons.straighten, 'Jarak', 'Mengukur jarak sensor ke permukaan beras (cm) sebagai perkiraan tinggi isi wadah.'),
//        const SectionHeader('Komunikasi data'),
//        _item(context, Icons.sensors, 'MQTT', 'Menerima data sensor dan status alat secara real-time, serta mengirim perintah kontrol kipas, heater, dan servo dispenser.'),
//        _item(context, Icons.cloud_outlined, 'REST API', 'Mengambil data yang disimpan atau diproses backend. Koneksi database dilakukan lewat backend.'),
        const SectionHeader('Kontrol'),
        _item(context, Icons.tune, 'Kipas, heater, dan dispenser',
            'Pada mode Manual, pengguna dapat menyalakan kipas dan heater, serta membuka servo dispenser dengan target berat tertentu. Berat beras yang dituang ditampilkan langsung.'),
//        const SectionHeader('Informasi'),
//        _item(context, Icons.tag, 'Versi 1.0.0',
//            'Akun dan data riwayat berasal dari server. Perintah kontrol dikirim lewat MQTT dan dikonfirmasi oleh alat.'),
      ]),
    );
  }
}
