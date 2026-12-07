FactoryBot.define do
  factory :computer do
    user
    sequence(:name) { |n| "Packard Bell Legend #{n}00" }
    manufacturer { "Packard Bell" }
    release_year { 1994 }
    form_factor { "desktop" }
    status { "working" }

    trait :with_hardware do
      cpu { "Intel 486DX2 66 MHz" }
      memory { "16 MB" }
      graphics { "Cirrus Logic GD5428" }
      sound { "Sound Blaster 16" }
      drives { "3.5\" 1.44 MB floppy\nMitsumi 2× CD-ROM" }
      operating_system { "MS-DOS 6.22" }
    end
  end
end
