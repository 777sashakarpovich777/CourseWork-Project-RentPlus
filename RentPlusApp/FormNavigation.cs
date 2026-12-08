using System.Linq;
using System.Windows.Forms;

namespace RentPlusApp
{
    internal static class FormNavigation
    {
        public static void OpenChild(Form parent, Form child)
        {
            child.FormClosed += (s, e) => ShowLogin();
            parent.Hide();
            child.Show();
        }

        public static void ShowLogin()
        {
            FormLogin login = Application.OpenForms.OfType<FormLogin>().FirstOrDefault();
            if (login == null || login.IsDisposed)
            {
                login = new FormLogin();
                login.Show();
            }
            else
            {
                login.ClearFields();
                login.Show();
                login.BringToFront();
            }
        }

        public static void ReturnToLogin(Form current)
        {
            ShowLogin();
            current.Close();
        }
    }
}
