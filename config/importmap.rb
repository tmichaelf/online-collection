# Pin npm packages by running ./bin/importmap

pin "application"
pin "@hotwired/turbo-rails", to: "turbo.min.js"
pin "@hotwired/stimulus", to: "stimulus.min.js"
pin "@hotwired/stimulus-loading", to: "stimulus-loading.js"
pin_all_from "app/javascript/controllers", under: "controllers"
pin "@rails/activestorage", to: "activestorage.esm.js"

# three.js 0.187.0, loaded only on pages with a 3D box viewer.
pin "three", preload: false
pin "three/core", to: "three.core.js", preload: false
pin "three/addons/controls/OrbitControls.js", to: "three--orbit-controls.js", preload: false

# Trix and Action Text, loaded only on admin pages, where notes are edited.
pin "trix", preload: false
pin "@rails/actiontext", to: "actiontext.esm.js", preload: false

# ActiveAdmin's scripts (rails-ujs, flowbite and its own features), from the gem, loaded only in the admin area.
pin "active_admin", preload: false
pin "flowbite", preload: false
pin "@rails/ujs", to: "rails_ujs_esm.js", preload: false
pin_all_from ActiveAdmin::Engine.root.join("app/javascript/active_admin"), under: "active_admin", preload: false
