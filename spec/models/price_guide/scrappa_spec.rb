require "rails_helper"

RSpec.describe PriceGuide::Scrappa do
  before do
    with_scrappa_key
    allow(described_class).to receive(:retry_delay).and_return(0)
  end

  let(:url) { %r{scrappa\.co/api/pricecharting/search} }
  let(:drift) { { success: false, error: { code: "PARSER_DRIFT", message: "The PriceCharting response could not be read. Please retry later.", retryable: true } } }

  it "tries once more when Scrappa says a failure is worth retrying" do
    stub_request(:get, url).to_return_json({ status: 503, body: drift }, { status: 200, body: { success: true, data: { items: [] } } })

    expect(described_class.get("/pricecharting/search", query: "Caesar III")).to eq("items" => [])
    expect(WebMock).to have_requested(:get, url).twice
  end

  it "passes on Scrappa's own reason when it still fails" do
    stub_request(:get, url).to_return_json(status: 503, body: drift)

    expect { described_class.get("/pricecharting/search", query: "Caesar III") }
      .to raise_error(PriceGuide::Error, "Scrappa couldn't answer /pricecharting/search (503): The PriceCharting response could not be read. Please retry later. (PARSER_DRIFT)")
    expect(WebMock).to have_requested(:get, url).twice
  end

  it "doesn't retry failures Scrappa doesn't mark retryable, and copes with bodies that aren't JSON" do
    stub_request(:get, url).to_return(status: 502, body: "<html>Bad gateway</html>")

    expect { described_class.get("/pricecharting/search", query: "Doom") }
      .to raise_error(PriceGuide::Error, "Scrappa couldn't answer /pricecharting/search: scrappa.co answered 502")
    expect(WebMock).to have_requested(:get, url).once
  end
end
