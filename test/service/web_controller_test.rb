ENV['APP_ENV'] = 'test'
# $LOAD_PATH.unshift File.expand_path('../../service', __FILE__)

require_relative '../../service/web_controller'
require 'minitest/autorun'
require 'rack/test'

class WebControllerTest < Minitest::Test
  include Rack::Test::Methods

  def app
    Sinatra::Application
  end

  def test_has_a_health_check
    get '/api/health'
    assert last_response.ok?
    assert_equal 'QRDA Export Service is up', last_response.body
  end

  def test_qrda_with_empty_payload
    put 'api/qrda'
    assert_equal 400, last_response.status
  end

  def test_sanitize_qrda_diagnosis_fields
    patient_json = {
      "dataElements" => [
        {
          "_type" => "QDM::Diagnosis",
          "effectiveTime" => nil,
          "status" => nil,
          "prevalencePeriod" => { "low" => "2024-01-01T00:00:00Z" },
          "authorDatetime" => "2024-01-02T00:00:00Z"
        },
        {
          "_type" => "QDM::EncounterPerformed",
          "effectiveTime" => "unchanged",
          "status" => "performed"
        }
      ]
    }

    sanitized = sanitize_qrda_diagnosis_fields(patient_json)
    diagnosis = sanitized["dataElements"].first

    refute diagnosis.key?("effectiveTime")
    refute diagnosis.key?("status")
    assert_equal({ "low" => "2024-01-01T00:00:00Z" }, diagnosis["prevalencePeriod"])
    assert_equal "2024-01-02T00:00:00Z", diagnosis["authorDatetime"]
    assert_equal "unchanged", sanitized["dataElements"].last["effectiveTime"]
    assert_equal "performed", sanitized["dataElements"].last["status"]
  end

  def test_map_source_data_criteria
    criteria = {
      "oid" => "2.16.840.1.113762.1.4.1151.59",
      "title" => "Hospital Services for Urology",
      "description" => "Encounter, Performed: Hospital Services for Urology",
      "type" => "EncounterPerformed",
      "drc" => false,
      "codeId" => nil,
      "name" => "Hospital Services for Urology"
    }
    source_criteria = map_source_data_criteria(criteria)
    assert source_criteria.is_a?(QDM::EncounterPerformed)
    assert_equal criteria["oid"], source_criteria.codeListId
    assert_equal criteria["description"], source_criteria.description
  end
end