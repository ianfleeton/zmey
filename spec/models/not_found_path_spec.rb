require "rails_helper"

RSpec.describe NotFoundPath, type: :model do
  include ActiveSupport::Testing::TimeHelpers

  describe ".record" do
    it "creates a path with one hit" do
      NotFoundPath.record(path: "/old", referer: "https://example.org/")
      expect(NotFoundPath.sole).to have_attributes(
        path: "/old", hit_count: 1, last_referer: "https://example.org/"
      )
    end

    it "adds to the hit count and updates when it was last seen" do
      NotFoundPath.record(path: "/old", referer: "https://example.org/")
      travel 1.day do
        NotFoundPath.record(path: "/old")
        found = NotFoundPath.sole
        expect(found.hit_count).to eq 2
        expect(found.last_seen_at).to be_within(1.second).of(Time.current)
        expect(found.last_referer).to eq "https://example.org/"
      end
    end

    it "truncates long paths and referrers" do
      NotFoundPath.record(path: "/" + "a" * 300, referer: "https://x/" + "b" * 300)
      expect(NotFoundPath.sole.path.length).to eq 255
      expect(NotFoundPath.sole.last_referer.length).to eq 255
    end
  end

  describe ".prune" do
    it "deletes paths not seen for 60 days" do
      NotFoundPath.record(path: "/stale")
      travel 61.days do
        NotFoundPath.record(path: "/fresh")
        NotFoundPath.prune
        expect(NotFoundPath.pluck(:path)).to eq ["/fresh"]
      end
    end
  end

  describe "#slug" do
    it "is the path without its leading slash" do
      expect(NotFoundPath.new(path: "/a/b").slug).to eq "a/b"
    end
  end
end
