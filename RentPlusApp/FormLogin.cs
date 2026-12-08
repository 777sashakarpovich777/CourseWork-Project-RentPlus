using System;
using System.Data.SqlClient;
using System.Windows.Forms;

namespace RentPlusApp
{
    public partial class FormLogin : Form
    {
        private string connectionString = @"Data Source=DESKTOP-056RCLV;Initial Catalog=RentPlusDB;Integrated Security=True";

        public FormLogin()
        {
            InitializeComponent();
        }

        public void ClearFields()
        {
            txtLogin.Clear();
            txtPassword.Clear();
            lblError.Text = string.Empty;
        }

        private void btnLogin_Click(object sender, EventArgs e)
        {
            string login = txtLogin.Text.Trim();
            string password = txtPassword.Text.Trim();

            if (string.IsNullOrEmpty(login) || string.IsNullOrEmpty(password))
            {
                lblError.Text = "Введите логин и пароль";
                return;
            }

            try
            {
                if (login == "admin" && password == "admin123")
                {
                    FormNavigation.OpenChild(this, new FormAdmin());
                    return;
                }

                if (login == "admin")
                {
                    lblError.Text = "Неверный пароль администратора";
                    return;
                }

                string query = "SELECT client_id FROM Users WHERE login = @login AND password = @password";

                using (SqlConnection conn = new SqlConnection(connectionString))
                {
                    conn.Open();
                    SqlCommand cmd = new SqlCommand(query, conn);
                    cmd.Parameters.AddWithValue("@login", login);
                    cmd.Parameters.AddWithValue("@password", password);

                    object result = cmd.ExecuteScalar();

                    if (result != null)
                    {
                        int clientId = Convert.ToInt32(result);
                        FormNavigation.OpenChild(this, new FormUser(clientId));
                    }
                    else
                    {
                        lblError.Text = "Неверный логин или пароль";
                    }
                }
            }
            catch (Exception ex)
            {
                MessageBox.Show("Ошибка: " + ex.Message, "Ошибка", MessageBoxButtons.OK, MessageBoxIcon.Error);
                lblError.Text = "Ошибка подключения к базе данных";
            }
        }

        private void btnRegister_Click_1(object sender, EventArgs e)
        {
            FormNavigation.OpenChild(this, new FormRegister());
        }
    }
}
