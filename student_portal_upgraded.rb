#!/data/data/com.termux/files/usr/bin/ruby
require 'cgi'
require 'json'
require 'fileutils'
cgi = CGI.new
DATA_FILE = '/data/data/com.termux/files/usr/var/student_portal.json'
FileUtils.mkdir_p(File.dirname(DATA_FILE))

def load_students
  File.exist?(DATA_FILE) ? JSON.parse(File.read(DATA_FILE)) : []
rescue
  []
end

def save_students(data)
  File.write(DATA_FILE, JSON.pretty_generate(data))
end

def esc(value)
  CGI.escapeHTML(value.to_s)
end

def field(name)
  cgi_value = $cgi.params[name]
  cgi_value ? cgi_value.first.to_s : ''
end

def nav
  %q(<nav>
  <a href="?page=dashboard">Dashboard</a><a href="?page=add">Add Student</a>
  <a href="?page=students">View Students</a><a href="?page=attendance">Attendance</a>
  <a href="?page=results">Marks & Results</a><a href="?page=fees">Fees</a>
  <a href="?page=login">Logout</a></nav>)
end

def layout(title, body, logged_in=true)
  menu = logged_in ? nav : ''
  <<~HTML
  <!doctype html><html><head><meta name="viewport" content="width=device-width,initial-scale=1">
  <title>#{esc(title)}</title><style>
  *{box-sizing:border-box}body{margin:0;background:#f1f5f9;color:#263449;font-family:Arial,sans-serif}
  header{background:linear-gradient(120deg,#4338ca,#9333ea);color:white;text-align:center;padding:22px 12px}
  header h1{font-size:26px;margin:0 0 8px}header p{margin:0;font-size:16px}
  nav{background:#1e293b;padding:12px;display:flex;gap:8px;justify-content:center;flex-wrap:wrap}
  nav a{background:#334155;color:white;text-decoration:none;padding:11px 14px;border-radius:8px}
  nav a:hover,button:hover{opacity:.88}
  main{max-width:1000px;margin:22px auto;padding:0 13px}.card{background:white;padding:20px;margin-bottom:18px;border-radius:14px;box-shadow:0 3px 14px #0001}
  .stats{display:grid;grid-template-columns:repeat(auto-fit,minmax(140px,1fr));gap:12px}
  .stat{padding:18px;border-radius:12px;color:white;background:linear-gradient(135deg,#2563eb,#7c3aed)}
  .stat b{display:block;font-size:27px;margin-top:8px}
  label{display:block;font-weight:bold;margin-top:13px}input,select{width:100%;padding:12px;margin-top:6px;border:1px solid #cbd5e1;border-radius:8px;font-size:15px}
  button,.btn{display:inline-block;border:0;background:#6d28d9;color:white;padding:11px 16px;margin-top:15px;border-radius:8px;font-size:15px;text-decoration:none;cursor:pointer}
  .danger{background:#dc2626}.secondary{background:#475569}.success{color:#15803d}.error{color:#dc2626}
  .table-wrap{overflow-x:auto}table{border-collapse:collapse;width:100%;min-width:540px}th,td{padding:11px;border-bottom:1px solid #e2e8f0;text-align:left}
  th{background:#ede9fe;color:#4c1d95}.inline{display:inline}.small{font-size:13px;color:#64748b}
  footer{text-align:center;color:#64748b;padding:22px}
  @media(max-width:520px){header h1{font-size:22px}.card{padding:16px}nav a{padding:10px;font-size:13px}}
  </style></head><body><header><h1>🎓 Student Management Portal</h1><p>Smart College Administration System</p></header>
  #{menu}<main>#{body}</main><footer>Student Management Portal | Ruby CGI Project</footer></body></html>
  HTML
end

$cgi = cgi
students = load_students
students.each do |s|
  s['marks'] ||= {}
  s['attendance_history'] ||= []
  s['fees'] ||= []
end
action = field('action')
page = field('page')
message = ''

case action
when 'login'
  if field('username') == 'admin' && field('password') == 'admin123'
    page = 'dashboard'
  else
    page = 'login'
    message = '<p class="error">Invalid username or password.</p>'
  end
when 'add_student'
  id = field('id').strip
  name = field('name').strip
  if id.empty? || name.empty?
    message = '<p class="error">Student ID and name are required.</p>'
    page = 'add'
  elsif students.any? { |s| s['id'].to_s == id }
    message = '<p class="error">Student ID already exists.</p>'
    page = 'add'
  else
    students << {'id'=>id,'name'=>name,'email'=>field('email'),'phone'=>field('phone'),
      'department'=>field('department'),'year'=>field('year'),'attendance'=>'Not Marked',
      'attendance_history'=>[],'marks'=>{},'fees'=>[]}
    save_students(students)
    message = '<p class="success">Student registered successfully!</p>'
    page = 'students'
  end
when 'delete'
  students.reject! { |s| s['id'].to_s == field('student_id') }
  save_students(students)
  message = '<p class="success">Student deleted.</p>'
  page = 'students'
when 'edit_student'
  s = students.find { |x| x['id'].to_s == field('id') }
  if s && !field('name').strip.empty?
    s['name']=field('name').strip
    s['email']=field('email')
    s['phone']=field('phone')
    s['department']=field('department')
    s['year']=field('year')
    save_students(students)
    message = '<p class="success">Student details updated.</p>'
    page='students'
  else
    message = '<p class="error">Student not found or name is empty.</p>'
    page='students'
  end
when 'attendance'
  s = students.find { |x| x['id'].to_s == field('student_id') }
  if s
    status = field('status')
    s['attendance'] = status
    s['attendance_history'] ||= []
    s['attendance_history'] << {'date'=>Time.now.strftime('%Y-%m-%d'),'status'=>status}
    save_students(students)
    message = '<p class="success">Attendance saved successfully!</p>'
  else
    message = '<p class="error">Please register a student first.</p>'
  end
  page='attendance'
when 'marks'
  s = students.find { |x| x['id'].to_s == field('student_id') }
  subject = field('subject').strip
  raw = field('marks')
  if s && !subject.empty? && raw.match?(/\A\d{1,3}\z/) && raw.to_i <= 100
    s['marks'] ||= {}
    s['marks'][subject] = raw.to_i
    save_students(students)
    message = '<p class="success">Marks saved successfully!</p>'
  else
    message = '<p class="error">Enter a valid student, subject and marks from 0 to 100.</p>'
  end
  page='results'
when 'fees'
  s = students.find { |x| x['id'].to_s == field('student_id') }
  amount = field('amount')
  if s && amount.match?(/\A\d+(\.\d{1,2})?\z/) && amount.to_f > 0
    s['fees'] ||= []
    s['fees'] << {'amount'=>amount.to_f,'status'=>field('fee_status'),'date'=>Time.now.strftime('%Y-%m-%d'),'note'=>field('note')}
    save_students(students)
    message = '<p class="success">Fee record saved.</p>'
  else
    message = '<p class="error">Enter a valid fee amount.</p>'
  end
  page='fees'
end

options = students.map { |s| "<option value=\"#{esc(s['id'])}\">#{esc(s['id'])} - #{esc(s['name'])}</option>" }.join
content = case page
when 'dashboard'
  present = students.count { |s| s['attendance']=='Present' }
  all_marks = students.flat_map { |s| (s['marks']||{}).values.map(&:to_f) }
  average = all_marks.empty? ? 0 : (all_marks.sum / all_marks.length).round(1)
  <<~HTML
  <h2>📊 Dashboard</h2>#{message}<div class="stats">
  <div class="stat">Total Students<b>#{students.length}</b></div>
  <div class="stat">Departments<b>#{students.map{|s|s['department']}.uniq.length}</b></div>
  <div class="stat">Present Today<b>#{present}</b></div>
  <div class="stat">Average Marks<b>#{average}%</b></div></div>
  <div class="card"><h3>Welcome, Administrator!</h3><p>Manage student profiles, attendance, marks and fee records.</p></div>
  HTML
when 'add'
  <<~HTML
  <div class="card"><h2>➕ Register New Student</h2>#{message}<form method="post">
  <input type="hidden" name="action" value="add_student"><label>Student ID</label><input name="id" required placeholder="Example: 101">
  <label>Student Name</label><input name="name" required placeholder="Full name"><label>Email</label><input type="email" name="email">
  <label>Phone Number</label><input name="phone" type="tel"><label>Department</label><select name="department">
  <option>CSE</option><option>CSE-AI</option><option>CSE-DS</option><option>ECE</option><option>EEE</option><option>Mechanical</option><option>Civil</option></select>
  <label>Academic Year</label><select name="year"><option>1st Year</option><option>2nd Year</option><option>3rd Year</option><option>4th Year</option></select>
  <button>Register Student</button></form></div>
  HTML
when 'students'
  rows = students.map do |s|
    "<tr><td>#{esc(s['id'])}</td><td>#{esc(s['name'])}</td><td>#{esc(s['email'])}</td><td>#{esc(s['department'])}</td><td><a class=\"btn secondary\" href=\"?page=profile&id=#{CGI.escape(s['id'].to_s)}\">Profile / Edit</a><form class=\"inline\" method=\"post\"><input type=\"hidden\" name=\"action\" value=\"delete\"><input type=\"hidden\" name=\"student_id\" value=\"#{esc(s['id'])}\"><button class=\"danger\" onclick=\"return confirm('Delete this student?')\">Delete</button></form></td></tr>"
  end.join
  <<~HTML
  <div class="card"><h2>👨‍🎓 Student Records</h2>#{message}<input id="search" placeholder="Search by name, ID or department..." oninput="filterRows()">
  <div class="table-wrap"><table id="studentTable"><tr><th>ID</th><th>Name</th><th>Email</th><th>Department</th><th>Actions</th></tr>#{rows}</table></div></div>
  <script>function filterRows(){let q=document.getElementById('search').value.toLowerCase();document.querySelectorAll('#studentTable tr').forEach((r,i)=>{if(i)r.style.display=r.innerText.toLowerCase().includes(q)?'':'none'})}</script>
  HTML
when 'profile'
  s = students.find { |x| x['id'].to_s == field('id') }
  if s
    marks = (s['marks']||{}).map { |sub,score| "<tr><td>#{esc(sub)}</td><td>#{esc(score)}</td></tr>" }.join
    fees = (s['fees']||[]).map { |f| "<tr><td>#{esc(f['date'])}</td><td>₹#{esc(f['amount'])}</td><td>#{esc(f['status'])}</td><td>#{esc(f['note'])}</td></tr>" }.join
    <<~HTML
    <div class="card"><h2>👤 Student Profile</h2><p><b>ID:</b> #{esc(s['id'])}</p><p><b>Name:</b> #{esc(s['name'])}</p>
    <p><b>Email:</b> #{esc(s['email'])}</p><p><b>Phone:</b> #{esc(s['phone'])}</p><p><b>Department:</b> #{esc(s['department'])}</p><p><b>Year:</b> #{esc(s['year'])}</p>
    <h3>Edit Details</h3><form method="post"><input type="hidden" name="action" value="edit_student"><input type="hidden" name="id" value="#{esc(s['id'])}">
    <label>Name</label><input name="name" value="#{esc(s['name'])}" required><label>Email</label><input name="email" value="#{esc(s['email'])}">
    <label>Phone</label><input name="phone" value="#{esc(s['phone'])}"><label>Department</label><input name="department" value="#{esc(s['department'])}">
    <label>Year</label><input name="year" value="#{esc(s['year'])}"><button>Update Student</button></form></div>
    <div class="card"><h3>Marks</h3><div class="table-wrap"><table><tr><th>Subject</th><th>Marks</th></tr>#{marks}</table></div>
    <h3>Fee History</h3><div class="table-wrap"><table><tr><th>Date</th><th>Amount</th><th>Status</th><th>Note</th></tr>#{fees}</table></div></div>
    HTML
  else
    '<div class="card"><p>Student not found.</p></div>'
  end
when 'attendance'
  rows = students.map { |s| "<tr><td>#{esc(s['name'])}</td><td>#{esc(s['attendance'])}</td><td>#{(s['attendance_history']||[]).length}</td></tr>" }.join
  <<~HTML
  <div class="card"><h2>📋 Attendance Management</h2>#{message}<form method="post"><input type="hidden" name="action" value="attendance">
  <label>Select Student</label><select name="student_id" required>#{options}</select><label>Attendance Status</label><select name="status"><option>Present</option><option>Absent</option></select><button>Save Attendance</button></form></div>
  <div class="card"><h3>Attendance Records</h3><div class="table-wrap"><table><tr><th>Student</th><th>Latest Status</th><th>Entries Recorded</th></tr>#{rows}</table></div></div>
  HTML
when 'results'
  rows = students.flat_map { |s| (s['marks']||{}).map { |sub,score| "<tr><td>#{esc(s['name'])}</td><td>#{esc(sub)}</td><td>#{esc(score)}</td><td>#{score.to_i>=90 ? 'A+' : score.to_i>=80 ? 'A' : score.to_i>=70 ? 'B' : score.to_i>=60 ? 'C' : score.to_i>=40 ? 'D' : 'F'}</td></tr>" } }.join
  <<~HTML
  <div class="card"><h2>🏆 Marks & Results</h2>#{message}<form method="post"><input type="hidden" name="action" value="marks">
  <label>Select Student</label><select name="student_id" required>#{options}</select><label>Subject</label><input name="subject" required placeholder="Example: Ruby Programming">
  <label>Marks (out of 100)</label><input type="number" name="marks" min="0" max="100" required><button>Save Marks</button></form></div>
  <div class="card"><h3>Student Results</h3><div class="table-wrap"><table><tr><th>Student</th><th>Subject</th><th>Marks</th><th>Grade</th></tr>#{rows}</table></div><p class="small">Grade scale: A+ 90–100, A 80–89, B 70–79, C 60–69, D 40–59, F below 40.</p></div>
  HTML
when 'fees'
  fee_rows = students.flat_map { |s| (s['fees']||[]).map { |f| "<tr><td>#{esc(s['name'])}</td><td>#{esc(f['date'])}</td><td>₹#{esc(f['amount'])}</td><td>#{esc(f['status'])}</td><td>#{esc(f['note'])}</td></tr>" } }.join
  <<~HTML
  <div class="card"><h2>💰 Fees Management</h2>#{message}<form method="post"><input type="hidden" name="action" value="fees">
  <label>Select Student</label><select name="student_id" required>#{options}</select><label>Amount (₹)</label><input type="number" name="amount" min="1" step="0.01" required>
  <label>Payment Status</label><select name="fee_status"><option>Paid</option><option>Pending</option></select><label>Note / Semester</label><input name="note" placeholder="Example: 3rd semester fee"><button>Save Fee Record</button></form></div>
  <div class="card"><h3>Fee Records</h3><div class="table-wrap"><table><tr><th>Student</th><th>Date</th><th>Amount</th><th>Status</th><th>Note</th></tr>#{fee_rows}</table></div></div>
  HTML
else
  <<~HTML
  <div class="card login"><h2>🔐 Admin Login</h2>#{message}<form method="post"><input type="hidden" name="action" value="login">
  <label>Username</label><input name="username" required placeholder="Enter username"><label>Password</label><input type="password" name="password" required placeholder="Enter password">
  <button>Login to Portal</button></form><p><b>Demo username:</b> admin</p><p><b>Demo password:</b> admin123</p></div>
  HTML
end

logged_in = !(page == 'login' || page.empty?)
puts cgi.out('type' => 'text/html; charset=utf-8') { layout(page.empty? ? 'Admin Login' : page.capitalize, content, logged_in) }
