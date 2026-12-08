using System;
using System.Data.SqlClient;
using System.Windows.Forms;

namespace RentPlusApp
{
    public partial class FormRegister : Form
    {
        private string connectionString = @"Data Source=DESKTOP-056RCLV;Initial Catalog=RentPlusDB;Integrated Security=True";

        public FormRegister()
        {
            InitializeComponent();
        }

        private void btnSave_Click(object sender, EventArgs e)
        {
            string login = txtLogin.Text.Trim();
            string password = txtPassword.Text;
            string confirmPassword = txtConfirmPassword.Text;

            string firstName = txtFirstName.Text.Trim();
            string lastName = txtLastName.Text.Trim();
            string patronymic = txtPatronymic.Text.Trim();
            string passportSeries = txtPassportSeries.Text.Trim();
            string passportNumber = txtPassportNumber.Text.Trim();
            string phone = txtPhone.Text.Trim();
            string email = txtEmail.Text.Trim();

            lblError.Text = string.Empty;

            if (string.IsNullOrEmpty(login) || string.IsNullOrEmpty(password))
            {
                lblError.Text = "Введите логин и пароль";
                return;
            }

            if (password != confirmPassword)
            {
                lblError.Text = "Пароли не совпадают";
                return;
            }

            if (string.IsNullOrEmpty(firstName) || string.IsNullOrEmpty(lastName))
            {
                lblError.Text = "Введите имя и фамилию";
                return;
            }

            try
            {
                using (SqlConnection conn = new SqlConnection(connectionString))
                {
                    conn.Open();
                    SqlTransaction transaction = conn.BeginTransaction();

                    try
                    {
                        string insertClientQuery = @"
                            INSERT INTO Clients (first_name, last_name, patronymic, passport_series, passport_number, phone, email, registration_date)
                            VALUES (@first_name, @last_name, @patronymic, @passport_series, @passport_number, @phone, @email, GETDATE());
                            SELECT SCOPE_IDENTITY();";

                        SqlCommand cmdClient = new SqlCommand(insertClientQuery, conn, transaction);
                        cmdClient.Parameters.AddWithValue("@first_name", firstName);
                        cmdClient.Parameters.AddWithValue("@last_name", lastName);
                        cmdClient.Parameters.AddWithValue("@patronymic", string.IsNullOrEmpty(patronymic) ? (object)DBNull.Value : patronymic);
                        cmdClient.Parameters.AddWithValue("@passport_series", passportSeries);
                        cmdClient.Parameters.AddWithValue("@passport_number", passportNumber);
                        cmdClient.Parameters.AddWithValue("@phone", phone);
                        cmdClient.Parameters.AddWithValue("@email", string.IsNullOrEmpty(email) ? (object)DBNull.Value : email);

                        int newClientId = Convert.ToInt32(cmdClient.ExecuteScalar());

                        string insertUserQuery = @"
                            INSERT INTO Users (login, password, role, client_id)
                            VALUES (@login, @password, N'Пользователь', @client_id)";

                        SqlCommand cmdUser = new SqlCommand(insertUserQuery, conn, transaction);
                        cmdUser.Parameters.AddWithValue("@login", login);
                        cmdUser.Parameters.AddWithValue("@password", password);
                        cmdUser.Parameters.AddWithValue("@client_id", newClientId);

                        cmdUser.ExecuteNonQuery();
                        transaction.Commit();

                        MessageBox.Show("Регистрация успешно завершена!", "Успех", MessageBoxButtons.OK, MessageBoxIcon.Information);
                        FormNavigation.ReturnToLogin(this);
                    }
                    catch (Exception ex)
                    {
                        transaction.Rollback();
                        lblError.Text = "Ошибка регистрации: " + ex.Message;
                    }
                }
            }
            catch (Exception ex)
            {
                lblError.Text = "Ошибка подключения: " + ex.Message;
            }
        }

        private void btnCancel_Click_1(object sender, EventArgs e)
        {
            FormNavigation.ReturnToLogin(this);
        }

        private void label8_Click(object sender, EventArgs e)
        {

        }
    }
}
