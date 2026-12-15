require "rails_helper"

RSpec.describe ImageUnzipper do
  around do |example|
    Dir.mktmpdir { |dir| @dir = dir and example.run }
  end

  it "yields the images in a zip file, ignoring folders and other files" do
    FileUtils.mkdir_p("#{@dir}/nested")
    File.binwrite("#{@dir}/nested/red.png", "png")
    File.write("#{@dir}/nested/notes.txt", "not an image")
    # A file name that would run a command if passed through a shell. The
    # command would run in the current directory, so check for its marker
    # there.
    marker = "unzipper-#{SecureRandom.hex(4)}"
    zip = "#{@dir}/images;touch #{marker};.zip"
    system("zip", "-qr", zip, "nested", chdir: @dir, exception: true)

    names = []
    ImageUnzipper.new(zip) { |image| names << image.original_filename }

    expect(names).to eq ["red.png"]
    expect(File.exist?(marker)).to be false
  ensure
    FileUtils.rm_f(marker) if marker
  end
end
