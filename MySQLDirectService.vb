Imports MySql.Data.MySqlClient
Imports System.Data

Public Class MySQLDirectService
    ' Patrón Singleton en VB.NET
    Private Shared _instance As MySQLDirectService
    Private Shared ReadOnly _lock As New Object()
    Private ReadOnly _connectionString As String = "Server=localhost;Database=repsystem;Uid=root;Pwd=tu_password;"

    Public Shared Function GetInstance() As MySQLDirectService
        If _instance Is Nothing Then
            SyncLock _lock
                If _instance Is Nothing Then
                    _instance = New MySQLDirectService()
                End If
            End SyncLock
        End If
        Return _instance
    End Function

    ' Equivalente al método query en Dart
    Public Function Query(sql As String, Optional parameters As Dictionary(Of String, Object) = Nothing) As DataTable
        Dim dt As New DataTable()
        Using conn As New MySqlConnection(_connectionString)
            Try
                conn.Open()
                Using cmd As New MySqlCommand(sql, conn)
                    If parameters IsNot Nothing Then
                        For Each param In parameters
                            cmd.Parameters.AddWithValue(param.Key, param.Value)
                        Next
                    End If
                    Dim adapter As New MySqlDataAdapter(cmd)
                    adapter.Fill(dt)
                End Using
            Catch ex As Exception
                Throw New Exception("Error en la base de datos: " & ex.Message)
            End Try
        End Using
        Return dt
    End Function
End Class