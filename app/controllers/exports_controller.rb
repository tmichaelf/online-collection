# Downloads of the signed-in collector's own collection as CSV files, one for each kind of thing
# they keep: /exports/titles.csv, /exports/computers.csv, /exports/magazines.csv and
# /exports/wantlist.csv. Linked from the account page. Always the current user's things: there is
# no way to name another collector here.
class ExportsController < ApplicationController
  def show
    export = CollectionExport.for(current_user, params.expect(:id))
    send_data export.to_csv, filename: export.filename, type: :csv, disposition: :attachment
  end
end
