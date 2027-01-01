require 'test_helper'

class Report::ConsumptionTaxStatementsControllerTest < ActionController::TestCase

  def setup
    sign_in user
  end

  def test_帳票様式を指定しない場合は一覧画面
    get :index

    assert_response :success
    assert_template 'report/consumption_tax_statements/index'
  end

  # 会計年度の末日時点で有効な様式が選択されること
  {
    'form1' => {2009 => '00000000', 2025 => '20200401'},
    'form2' => {2009 => '00000000', 2025 => '20200401'},
    'appendix1_b3' => {2009 => '00000000', 2025 => '20200401'},
    'appendix2_b3' => {2009 => '00000000', 2022 => '20200401', 2025 => '20230401'}
  }.each do |report_type, templates|
    templates.each do |fiscal_year, template|
      define_method "test_#{report_type}_#{fiscal_year}年度" do
        get :index, params: {commit: true, finder: {report_type: report_type, fiscal_year: fiscal_year}}

        assert_response :success
        assert_template "report/consumption_tax_statements/#{report_type}/#{template}"
        assert_equal fiscal_year, assigns(:model).fiscal_year.fiscal_year
      end
    end
  end

end
