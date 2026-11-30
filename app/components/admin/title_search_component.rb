# The search box at the top of the admin dashboard: type part of a title's name and matching
# titles appear beneath it, each linking to its admin page. The form loads its results into a
# Turbo Frame from Admin::TitleSearchesController; the title-search Stimulus controller sends
# it as you type and lets the arrow keys move through the results.
class Admin::TitleSearchComponent < ApplicationComponent
end
