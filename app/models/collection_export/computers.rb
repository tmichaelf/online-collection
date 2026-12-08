# The computers the collector owns, with their whole hardware spec sheet. Multi-line fields such
# as drives keep one entry per line inside the cell.
class CollectionExport::Computers < CollectionExport
  def headers
    [ "Name", "Manufacturer", "Release year", "Form factor", "Status", "Serial number", "Acquired on",
      *Computer::HARDWARE.values, "Notes" ]
  end

  def records
    user.computers.by_name.includes(:rich_text_notes)
  end

  def row(computer)
    [ computer.name, computer.manufacturer, computer.release_year, Computer.form_factor_label(computer.form_factor),
      Computer.status_label(computer.status), computer.serial_number, computer.acquired_on,
      *Computer::HARDWARE.keys.map { |field| computer.public_send(field).presence }, plain_text(computer.notes) ]
  end
end
