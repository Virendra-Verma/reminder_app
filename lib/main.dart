import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:timezone/data/latest.dart' as tzdata;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  tzdata.initializeTimeZones();
  tz.setLocalLocation(tz.getLocation('Asia/Kolkata'));

  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
      FlutterLocalNotificationsPlugin();

  const AndroidInitializationSettings initSettingsAndroid =
      AndroidInitializationSettings('@mipmap/ic_launcher');

  const InitializationSettings initSettings =
      InitializationSettings(android: initSettingsAndroid);

  await flutterLocalNotificationsPlugin.initialize(initSettings);

  runApp(ReminderApp(flutterLocalNotificationsPlugin));
}

class ReminderApp extends StatelessWidget {
  final FlutterLocalNotificationsPlugin notificationsPlugin;
  const ReminderApp(this.notificationsPlugin, {super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Reminder App',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.indigo),
      home: ReminderScreen(notificationsPlugin: notificationsPlugin),
    );
  }
}

class ReminderScreen extends StatefulWidget {
  final FlutterLocalNotificationsPlugin notificationsPlugin;
  const ReminderScreen({super.key, required this.notificationsPlugin});

  @override
  State<ReminderScreen> createState() => _ReminderScreenState();
}

class _ReminderScreenState extends State<ReminderScreen> {
  String? selectedDay;
  TimeOfDay? selectedTime;
  String? selectedActivity;

  final List<String> days = [
    "Monday","Tuesday","Wednesday","Thursday","Friday","Saturday","Sunday"
  ];

  final List<String> activities = [
    "Wake up",
    "Go to gym",
    "Breakfast",
    "Meetings",
    "Lunch",
    "Quick nap",
    "Go to library",
    "Dinner",
    "Go to sleep"
  ];

  int _weekdayFromName(String day) {
    switch(day) {
      case "Monday": return DateTime.monday;
      case "Tuesday": return DateTime.tuesday;
      case "Wednesday": return DateTime.wednesday;
      case "Thursday": return DateTime.thursday;
      case "Friday": return DateTime.friday;
      case "Saturday": return DateTime.saturday;
      case "Sunday": return DateTime.sunday;
      default: return DateTime.monday;
    }
  }

  tz.TZDateTime _nextInstanceOfWeekdayTime(int weekday, TimeOfDay time) {
    final tz.TZDateTime now = tz.TZDateTime.now(tz.local);
    tz.TZDateTime scheduled = tz.TZDateTime(tz.local, now.year, now.month, now.day, time.hour, time.minute);
    // If scheduled is before now or not the desired weekday, advance day by day
    int attempts = 0;
    while ((scheduled.weekday != weekday) || scheduled.isBefore(now)) {
      scheduled = scheduled.add(const Duration(days:1));
      attempts += 1;
      if (attempts > 8) break;
    }
    return scheduled;
  }

  Future<void> scheduleWeeklyNotification(
      String day, TimeOfDay time, String activity) async {

    final int weekday = _weekdayFromName(day);
    final tz.TZDateTime firstSchedule = _nextInstanceOfWeekdayTime(weekday, time);

    final androidDetails = AndroidNotificationDetails(
      'reminder_channel',
      'Reminders',
      importance: Importance.high,
      priority: Priority.high,
      sound: RawResourceAndroidNotificationSound('chime'),
      playSound: true,
    );

    await widget.notificationsPlugin.zonedSchedule(
      DateTime.now().millisecondsSinceEpoch.remainder(100000), // id
      'Reminder: $activity',
      "It's time to $activity",
      firstSchedule,
      NotificationDetails(android: androidDetails),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation: UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Reminder App")),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            DropdownButtonFormField<String>(
              value: selectedDay,
              decoration: const InputDecoration(labelText: "Select Day"),
              items: days.map((day) {
                return DropdownMenuItem(value: day, child: Text(day));
              }).toList(),
              onChanged: (val) => setState(() => selectedDay = val),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: () async {
                final picked = await showTimePicker(
                  context: context,
                  initialTime: TimeOfDay.now(),
                );
                if (picked != null) {
                  setState(() => selectedTime = picked);
                }
              },
              child: Text(selectedTime == null
                  ? "Pick Time"
                  : "Time: ${selectedTime!.format(context)}"),
            ),
            const SizedBox(height: 20),
            DropdownButtonFormField<String>(
              value: selectedActivity,
              decoration: const InputDecoration(labelText: "Select Activity"),
              items: activities.map((activity) {
                return DropdownMenuItem(value: activity, child: Text(activity));
              }).toList(),
              onChanged: (val) => setState(() => selectedActivity = val),
            ),
            const SizedBox(height: 40),
            ElevatedButton(
              onPressed: () {
                if (selectedDay != null &&
                    selectedTime != null &&
                    selectedActivity != null) {
                  scheduleWeeklyNotification(
                      selectedDay!, selectedTime!, selectedActivity!);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text("Reminder set for $selectedActivity on $selectedDay at ${selectedTime!.format(context)}")),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text("Please select all fields")),
                  );
                }
              },
              child: const Text("Set Reminder"),
            )
          ],
        ),
      ),
    );
  }
}