-- Local development data, applied by `supabase db reset`.

insert into public.faqs (question, answer, sort_order) values
  ('How do I add a vehicle?',
   'Open the Garage tab and tap Add vehicle. Your first vehicle becomes your default vehicle automatically.', 10),
  ('What is the default vehicle?',
   'It is the vehicle used on Home and when you add fuel, expenses or oil changes. You can switch it from Home or by tapping a vehicle in Garage.', 20),
  ('How is fuel average calculated?',
   'Wheelwise uses the distance between two full-tank fill-ups and the litres you added at the second one. Turn on Full tank when you fill up completely.', 30),
  ('How do oil change reminders work?',
   'Each vehicle has an oil change interval in km. Wheelwise counts down from your last oil change using your odometer readings and reminds you when you get close.', 40),
  ('How do I delete my account?',
   'Go to Profile, then Delete account. This removes your vehicles, entries and photos permanently.', 50);
