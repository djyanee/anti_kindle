# frozen_string_literal: true

# Compose runs these seeds when it first prepares an empty database; run them again with `bin/rails db:seed`, or
# under compose with `docker compose exec web bin/rails db:seed`. Running them twice on one day changes nothing.

# Readers get into the tool only through these seeds. The names are invented and the emails are on
# example.org, a reserved domain, so that a real mailer wired up later can reach nobody. Each reader is found or
# created by library card number.
[
  ["000101", "Przykładowa, Anna", "anna.przykladowa@example.org"],
  ["000102", "Testowy, Jan", "jan.testowy@example.org"],
  ["000103", "Zmyślona, Maria", "maria.zmyslona@example.org"],
  ["000104", "Fikcyjny, Piotr", "piotr.fikcyjny@example.org"],
  ["000105", "Wymyślona, Zofia", "zofia.wymyslona@example.org"],
  ["000106", "Próbny, Tomasz", "tomasz.probny@example.org"],
  ["000107", "Pokazowa, Ewa", "ewa.pokazowa@example.org"],
  ["000108", "Wzorcowy, Marek", "marek.wzorcowy@example.org"],
  ["000109", "Umowna, Katarzyna", "katarzyna.umowna@example.org"],
  ["000110", "Roboczy, Paweł", "pawel.roboczy@example.org"]
].each do |card_number, name, email|
  Reader.find_or_create_by!(card_number:) do |reader|
    reader.name = name
    reader.email = email
  end
end

# Books, each found by serial number and kept as listed here: one or more of every case a book can be in.
books = [
  ["000000", "Pan Tadeusz", "Mickiewicz, Adam"],               # never borrowed; the all-zero serial number
  ["004512", "Lalka", "Prus, Bolesław"],                       # three copies of one title: returned before,
  ["004513", "Lalka", "Prus, Bolesław"],                       # borrowed now after an earlier borrowing,
  ["004514", "Lalka", "Prus, Bolesław"],                       # and never borrowed
  ["010001", "Quo vadis", "Sienkiewicz, Henryk"],
  ["010002", "Chłopi", "Reymont, Władysław"],
  ["010003", "Ferdydurke", "Gombrowicz, Witold"],
  ["010004", "Solaris", "Lem, Stanisław"],
  ["010005", "Bogurodzica", "Anonymous"],                      # no personal author
  ["010006", "The Painted Bird", "Kosiński, Jerzy"],           # filed under "The", as entered
  ["010007", "Przedwiośnie", "Żeromski, Stefan"],
  ["010008", "Ziemia obiecana", "Reymont, Władysław"],
  ["010009", "Dziady", "Mickiewicz, Adam"],
  ["010010", "Wesele", "Wyspiański, Stanisław"],
  ["010011", "Potop", "Sienkiewicz, Henryk"],
  ["010012", "Kordian", "Słowacki, Juliusz"],
  ["010013", "Balladyna", "Słowacki, Juliusz"],
  ["010014", "Nad Niemnem", "Orzeszkowa, Eliza"],
  ["010015", "Granica", "Nałkowska, Zofia"],
  ["010016", "Medaliony", "Nałkowska, Zofia"],
  ["010017", "Słownik języka polskiego", "Polska Akademia Nauk"] # an organisation as author
].to_h do |serial_number, title, author|
  book = Book.find_or_initialize_by(serial_number:)
  book.update!(title:, author:)
  [serial_number, book]
end

readers = Reader.all.index_by(&:card_number)
today = Time.zone.today
# A time in Wrocław on the day the given number of days from today, negative for the past.
on_day = ->(days, time = "10:00") { Time.zone.parse("#{today + days} #{time}") }
# The time a book due back in the given number of days from today was borrowed.
due_in = ->(days, time = "10:00") { on_day[days - Borrowing::DAYS_UNTIL_DUE, time] }

# The seeded books' borrowings, dated from today. Every run erases them and records them again, so the reminder
# cases hold on the day the seeds last ran. Borrowings recorded through the API on a seeded book are lost then.
Borrowing.transaction do
  Borrowing.where(book: books.values).delete_all

  borrow = ->(serial_number, card_number, borrowed_at, returned_at = nil) {
    Borrowing.create!(book: books.fetch(serial_number), reader: readers.fetch(card_number), borrowed_at:, returned_at:)
  }

  # History: books that came back, one of them borrowed by two readers in turn, then borrowed again.
  borrow["004512", "000101", on_day[-120], on_day[-95, "16:30"]]
  borrow["004512", "000110", on_day[-80], on_day[-50, "12:15"]]
  borrow["004512", "000101", on_day[-40], on_day[-12, "09:05"]]
  borrow["004513", "000109", on_day[-200], on_day[-170, "15:00"]]
  borrow["010017", "000101", on_day[-60], on_day[-45, "11:40"]]

  # Borrowed now, due in 10 days: no reminder today.
  borrow["004513", "000110", due_in[10]]

  # Jan: a due-soon reminder for one book.
  borrow["010001", "000102", due_in[3]]
  # Maria: a due-soon reminder for two books borrowed the same day.
  borrow["010002", "000103", due_in[3, "09:15"]]
  borrow["010003", "000103", due_in[3, "16:30"]]
  # Piotr: a due-day reminder for one book.
  borrow["010004", "000104", due_in[0]]
  # Zofia: a due-day reminder for two books.
  borrow["010005", "000105", due_in[0, "09:15"]]
  borrow["010006", "000105", due_in[0, "16:30"]]
  # Tomasz: both reminders on the same morning, one for each book.
  borrow["010007", "000106", due_in[0]]
  borrow["010008", "000106", due_in[3]]
  # Ewa: borrowed just after midnight in Wrocław, which is still the day before in UTC. Due-soon today all the same.
  borrow["010009", "000107", due_in[3, "00:30"]]
  # Marek: books out that get no reminder today: overdue by 10 days and by 1 (no overdue notices), and due in
  # 1, 2 and 4 days.
  borrow["010010", "000108", due_in[-10]]
  borrow["010011", "000108", due_in[-1]]
  borrow["010012", "000108", due_in[1]]
  borrow["010013", "000108", due_in[2]]
  borrow["010014", "000108", due_in[4]]
  # Katarzyna: returned yesterday, books that would have been due today and in 3 days. No reminder.
  borrow["010015", "000109", due_in[0], on_day[-1, "14:00"]]
  borrow["010016", "000109", due_in[3], on_day[-1, "14:00"]]
end
