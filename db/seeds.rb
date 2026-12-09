# frozen_string_literal: true

# Readers get into the tool only through these seeds. The names are invented and the emails are on
# example.org, a reserved domain, so that a real mailer wired up later can reach nobody.
#
# Each reader is found or created by library card number, so running the seeds twice is safe. Compose runs
# them when it first prepares an empty database. No books are seeded.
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
