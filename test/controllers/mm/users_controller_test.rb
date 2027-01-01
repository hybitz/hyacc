require 'test_helper'

class Mm::UsersControllerTest < ActionController::TestCase
  include HyaccViewHelper

  def test_index
    sign_in freelancer
    get :index

    assert_response :success
    assert_template 'index'
    assert_not_nil assigns(:users)
  end

  def test_index_のページネーションは_Bootstrap_の_Pagination_で描画する
    freelancer.update!(slips_per_page: 5)
    sign_in freelancer
    get :index

    assert_response :success
    assert_operator assigns(:users).total_pages, :>, 1
    assert_select 'nav.pagination-nav ul.pagination li.page-item a.page-link'
    assert_select 'nav.pagination-nav ul.pagination li.page-item.active span.page-link', text: '1'
  end

  def test_show
    sign_in admin
    get :show, params: {id: user.id}, xhr: true

    assert_response :success
    assert_template 'show'

    assert_not_nil assigns(:user)
    assert assigns(:user).valid?
  end

  def test_new
    sign_in admin
    get :new, :xhr => true

    assert_response :success
    assert_template 'new'
    assert_not_nil assigns(:user)
  end

  def test_create_with_valid_branch_employees_params
    sign_in admin

    assert_difference 'User.count' do
      assert_difference 'BranchEmployee.count', 2 do
        post :create, xhr: true, params: user_params_with_valid_branch_employees
      end
    end
 
    assert_response :success
    
    u = assigns(:user)
    assert_not_nil u
    assert_not u.admin?
    assert_not_nil u.employee
    assert_equal 'test_create', u.employee.last_name
    assert_equal 'a', u.employee.first_name
    assert_equal 'M', u.employee.sex
    assert_equal '2009-01-01', u.employee.employment_date.to_fs
    assert_equal '2000-01-01', u.employee.birth.to_fs
    assert_equal 2, u.employee.default_branch.id
  end

  def test_createでadminを付与できる
    sign_in admin

    params = user_params_with_valid_branch_employees
    params[:user][:admin] = true

    post :create, xhr: true, params: params

    assert_response :success
    assert assigns(:user).admin?
  end

  def test_grant_admin
    sign_in admin

    post :grant_admin, params: {id: user.id}

    assert_redirected_to mm_employees_path
    assert user.reload.admin?
  end

  def test_revoke_admin
    other_admin = User.find(6)
    other_admin.update!(admin: true)

    sign_in admin
    post :revoke_admin, params: {id: other_admin.id, company_lock_version: admin.employee.company.lock_version}

    assert_redirected_to mm_employees_path
    assert_not other_admin.reload.admin?
  end

  def test_ログイン可能な管理権限を持つユーザーが1人のとき_adminを解除できない
    sign_in admin

    post :revoke_admin, params: {id: admin.id, company_lock_version: admin.employee.company.lock_version}

    assert_redirected_to mm_employees_path
    assert admin.reload.admin?
    assert flash[:is_error_message]
    assert_equal [ERR_LAST_ACTIVE_ADMIN_REVOKE], flash[:notice]
  end

  def test_ログイン可能な管理権限を持つユーザーが2人のとき_自分自身のadminを解除できる
    other_admin = User.find(6)
    other_admin.update!(admin: true)

    sign_in admin
    post :revoke_admin, params: {id: admin.id, company_lock_version: admin.employee.company.lock_version}

    assert_redirected_to root_path
    assert_not admin.reload.admin?
  end

  def test_ログイン可能な管理権限を持つユーザーが2人のとき_古いcompany_lock_versionで自身以外のadminを解除すると失敗する
    other_admin = User.find(6)
    other_admin.update!(admin: true)

    sign_in admin
    company = admin.employee.company
    stale_lock_version = company.lock_version
    company.touch

    post :revoke_admin, params: {id: other_admin.id, company_lock_version: stale_lock_version}

    assert_redirected_to mm_employees_path
    assert other_admin.reload.admin?
    assert flash[:is_error_message]
    assert_equal ERR_STALE_OBJECT, flash[:notice]
  end

  def test_create_with_invalid_branch_employees_params
    sign_in admin

    assert_no_difference 'User.count' do
      assert_no_difference 'BranchEmployee.count' do
        post :create, xhr: true, params: user_params_with_invalid_branch_employees
      end
    end
    assert assigns(:user).invalid?
    assert_response :success
    assert_template :new
  end

  def test_編集
    sign_in admin
    get :edit, xhr: true, params: {id: user.id}

    assert_response :success
    assert_template 'edit'

    assert_not_nil assigns(:user)
    assert assigns(:user).valid?
  end

  def test_更新
    sign_in admin
    patch :update, :xhr => true, :params => {:id => user.id, :user => user_params}
    assert_response :success
    assert_template 'common/reload'
  end

  def test_個人事業主で部門付き更新できること
    sign_in freelancer

    patch :update, xhr: true, params: {id: freelancer.id}.merge(
      user_params_for_update_with_branch_employees(freelancer)
    )

    assert_response :success
    assert_template 'common/reload'
    assert freelancer.employee.reload.branch_employees.any?
  end

  def test_他人を削除した場合_一覧に遷移すること
    sign_in admin
    delete :destroy, params: {id: user.id, company_lock_version: admin.employee.company.lock_version}
    assert_redirected_to :action => 'index'

    assert user.reload.deleted?
  end

  def test_ログイン可能な管理権限を持つユーザーが1人のとき_自分自身を削除できない
    sign_in admin
    delete :destroy, params: {id: admin.id, company_lock_version: admin.employee.company.lock_version}

    assert_redirected_to action: 'index'
    assert_not admin.reload.deleted?
    assert flash[:is_error_message]
    assert_equal [ERR_LAST_ACTIVE_ADMIN_DELETE], flash[:notice]
  end

  def test_ログイン可能な管理権限を持つユーザーが2人のとき_自分自身を削除できる
    other_admin = User.find(6)
    other_admin.update!(admin: true)

    sign_in admin
    delete :destroy, params: {id: admin.id, company_lock_version: admin.employee.company.lock_version}

    assert_redirected_to new_user_session_path
    assert admin.reload.deleted?
  end

  def test_ログイン可能な管理権限を持つユーザーが2人のとき_自身以外を削除できる
    other_admin = User.find(6)
    other_admin.update!(admin: true)

    sign_in admin
    delete :destroy, params: {id: other_admin.id, company_lock_version: admin.employee.company.lock_version}

    assert_redirected_to action: 'index'
    assert other_admin.reload.deleted?
  end

  def test_ログイン可能な管理権限を持つユーザーが2人のとき_古いcompany_lock_versionで自身以外を削除すると失敗する
    other_admin = User.find(6)
    other_admin.update!(admin: true)

    sign_in admin
    company = admin.employee.company
    stale_lock_version = company.lock_version
    company.touch

    delete :destroy, params: {id: other_admin.id, company_lock_version: stale_lock_version}

    assert_redirected_to action: 'index'
    assert_not other_admin.reload.deleted?
    assert flash[:is_error_message]
    assert_equal ERR_STALE_OBJECT, flash[:notice]
  end

  def test_ダイアログ上のエラーメッセージはフォームの項目順に表示されること
    sign_in admin
    post :create, xhr: true, params: { user: { login_id: "", password: "", email: "", 
      employee_attributes: {id: "", last_name: "", first_name: "", sex: "", birth: "", employment_date: "", zip_code: "", address: "", my_number: "" }}}
    user = assigns(:user)
    assert user.invalid?
    assert_equal [
      "ログインIDを入力してください", 
      "メールアドレスを入力してください", 
      "パスワードを入力してください", 
      "姓を入力してください", 
      "名を入力してください", 
      "性別を入力してください", 
      "生年月日を入力してください", 
      "入社日を入力してください", 
      "デフォルトの所属部門を設定してください。"
    ], flash[:notice]
    assert_response :success
    assert_template :new

    post :create, xhr: true, params: { 
      user: { 
        login_id: admin.login_id, password: 'あいうえお', email: 'zero@com',
        employee_attributes: { 
          last_name: 'test_create', first_name: '', employment_date: '2009-01-01', sex: 'M', birth: '2000-01-01', my_number: '１２３'
        }
      }, 
      employee: { 
        branch_employees_attributes: { 
          "0": { id: "", branch_id: "1", deleted: "0", default_branch: "0"}, 
          "1": { id: "", branch_id: "1", deleted: "0", default_branch: "0"} 
        }
      }
    }
    user = assigns(:user)
    assert user.invalid?
    assert_equal [
      "ログインIDはすでに存在します", 
      "メールアドレスは不正な値です",
      "パスワードは8文字以上で入力してください", 
      "パスワードは不正な値です",
      "名を入力してください", 
      "マイナンバーは数値で入力してください", 
      "デフォルトの所属部門を設定してください。", 
      "所属部門が重複しています。"
    ], flash[:notice]
    assert_response :success
    assert_template :new
  end
end
