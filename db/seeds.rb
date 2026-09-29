# Demo data is deliberately unavailable outside development.
if Rails.env.development?
  Time.use_zone('London') do
    school = Organization.find_or_create_by!(name: 'Oakwood Academy') { |record| record.time_zone = 'London' }
    users = [
      [ 'demo-technician', 'Alex Morgan', 'alex.morgan@oakwood.example', 'technician' ],
      [ 'demo-teacher', 'Sarah Mitchell', 'sarah.mitchell@oakwood.example', 'teacher' ],
      [ 'demo-james', 'James Wilson', 'james.wilson@oakwood.example', 'teacher' ],
      [ 'demo-emily', 'Emily Chen', 'emily.chen@oakwood.example', 'teacher' ],
      [ 'demo-daniel', 'Daniel Brooks', 'daniel.brooks@oakwood.example', 'teacher' ]
    ].map do |uid, name, email, role|
      user = User.find_or_create_by!(microsoft_uid: uid) { |record| record.assign_attributes(name: name, email: email) }
      school.memberships.find_or_create_by!(user: user) { |record| record.role = role }
      user
    end
    stock = [
      [ 'Compound microscopes', 'Biology', 16, 15, 'Prep room · Cabinet A', 'Carry using the arm and base.' ],
      [ 'Glass slides', 'Biology', 120, 10, 'Prep room · Drawer 2', 'Clean and dry before returning.' ],
      [ 'Onion cell slides', 'Biology', 30, 20, 'Biology · Cabinet B', 'Prepared slides for cell observations.' ],
      [ 'Bunsen burners', 'Chemistry', 24, 10, 'Chemistry · Cupboard 1', 'Check tubing before each use.' ],
      [ 'Safety goggles', 'General', 90, 5, 'Prep room · Safety station', 'Class sets available.' ],
      [ 'Beakers (250 ml)', 'Chemistry', 48, 10, 'Chemistry · Cupboard 2', 'Borosilicate glass.' ],
      [ 'Test tube racks', 'Chemistry', 20, 5, 'Chemistry · Cupboard 3', 'Six positions per rack.' ],
      [ 'Digital balances', 'Chemistry', 8, 15, 'Prep room · Shelf C', 'Calibrate before use.' ],
      [ 'Circuit kits', 'Physics', 15, 20, 'Physics · Cabinet A', 'Includes leads, cells, switches and lamps.' ],
      [ 'Ray boxes', 'Physics', 12, 10, 'Physics · Cabinet B', 'Check lamps and power supplies.' ],
      [ 'Bar magnets', 'Physics', 30, 0, 'Physics · Drawer 4', 'Store with keepers.' ],
      [ 'Measuring cylinders', 'Chemistry', 36, 5, 'Chemistry · Cupboard 2', '100 ml graduated cylinders.' ]
    ].map do |name, category, quantity, preparation, location, notes|
      school.equipment.find_or_create_by!(name: name) { |item| item.assign_attributes(category: category, quantity: quantity, preparation_minutes: preparation, location: location, notes: notes) }
    end
    today_start = Time.current.change(min: 0) + 1.hour
    lessons = [
      [ 'Exploring plant cells', users[1], 'Year 8 · 8B', 'Lab 03', today_start, [ [ 0, 12 ], [ 1, 24 ], [ 2, 24 ] ], 'approved', 'Please set out one microscope per pair and prepare the slides.' ],
      [ 'Acids, alkalis & indicators', users[2], 'Year 9 · 9A', 'Lab 01', today_start + 2.hours, [ [ 5, 24 ], [ 6, 12 ], [ 4, 30 ] ], 'approved', 'Equipment for six working groups, please.' ],
      [ 'Building simple circuits', users[3], 'Year 7 · 7C', 'Lab 02', today_start + 4.hours, [ [ 8, 12 ] ], 'pending', 'Please check that all lamps and switches work.' ],
      [ 'Investigating reaction rates', users[1], 'Year 10 · 10A', 'Lab 01', Date.tomorrow.in_time_zone.change(hour: 9), [ [ 5, 18 ], [ 7, 6 ], [ 4, 30 ] ], 'pending', 'Six groups. Please calibrate balances before the lesson.' ],
      [ 'Light & refraction', users[4], 'Year 8 · 8A', 'Lab 02', Date.tomorrow.in_time_zone.change(hour: 11), [ [ 9, 10 ] ], 'pending', 'One ray box for each group of three.' ],
      [ 'Observing microorganisms', users[3], 'Year 9 · 9C', 'Lab 03', today_start, [ [ 0, 10 ], [ 1, 20 ] ], 'pending', 'A microscope for each pair would be ideal.' ],
      [ 'Magnetic fields', users[2], 'Year 7 · 7B', 'Lab 02', (Date.current + 2).in_time_zone.change(hour: 10), [ [ 10, 20 ] ], 'approved', 'Please set out magnets before the lesson.' ]
    ]
    lessons.each do |title, user, class_name, room, starts_at, items, status, notes|
      next if school.equipment_requests.exists?(title: title)
      request = school.equipment_requests.new(title: title, user: user, class_name: class_name, room: room, starts_at: starts_at, ends_at: starts_at + 1.hour, notes: notes)
      items.each { |index, quantity| request.request_items.build(equipment: stock[index], quantity: quantity) }
      request.save!
      request.decide!('approved', users[0], 'Equipment will be ready in your lab.') if status == 'approved'
    end
    puts 'Oakwood Academy demo is ready. Sign in as a teacher or technician from /sign-in.'
  end
else
  puts 'Demo seeds skipped outside development.'
end
