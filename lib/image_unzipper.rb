class ImageUnzipper
  def initialize(zip_file)
    zip_dir = "#{Rails.root}/tmp/#{SecureRandom.hex}"
    zip_path = "#{zip_dir}/#{File.basename(zip_file)}"
    FileUtils.makedirs(zip_dir)
    FileUtils.cp(zip_file, zip_path)
    # -j junk paths, -qq quiet. Arguments are passed without a shell, so
    # characters in the file name can't run commands.
    system("unzip", "-j", "-qq", zip_path, "-d", zip_dir, exception: true)
    Dir.entries(zip_dir).select { |f| File.file?("#{zip_dir}/#{f}") && image?(f) }.each do |f|
      yield ImageFromZip.new("#{zip_dir}/#{f}")
    end
  ensure
    FileUtils.rm_rf(zip_dir)
  end

  # Provides a similar interface to an uploaded file.
  class ImageFromZip
    def initialize(path)
      @path = path
    end

    def read
      IO.read(@path)
    end

    def rewind
    end

    def original_filename
      File.basename(@path)
    end
  end

  private

  def image?(filename)
    [".jpg", ".png"].include?(filename[-4, 4].downcase) && filename[0] != "."
  end
end
