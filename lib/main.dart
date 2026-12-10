import 'package:flutter/material.dart';
import 'package:flutter_search_bar/flutter_search_bar.dart';
import 'service.dart';
import 'settings.dart';
import 'user.dart';
import 'validation.dart';

void main() => runApp(StateContainer(child: new MyApp()));

class StateContainer extends StatefulWidget {
  final Widget child;
  StateContainer({@required this.child});
  // This is the secret sauce. Write your own 'of' method that will behave
  // Exactly like MediaQuery.of and Theme.of
  // It basically says 'get the data from the widget of this type.
  static StateContainerState of(BuildContext context) {
    return (context.inheritFromWidgetOfExactType(_InheritedStateContainer)
            as _InheritedStateContainer)
        .data;
  }

  @override
  StateContainerState createState() {
    return StateContainerState();
  }
}

class StateContainerState extends State<StateContainer> {
  Service service;
  StateContainerState() {
    service = new Service();
  }

  @override
  void dispose() {
    service.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _InheritedStateContainer(data: this, child: widget.child);
  }
}

class _InheritedStateContainer extends InheritedWidget {
  // Data is your entire state. In our case just 'service'
  final StateContainerState data;

  // You must pass through a child and your state.
  _InheritedStateContainer({
    Key key,
    @required this.data,
    @required Widget child,
  }) : super(key: key, child: child);

  // This is a built in method which you can use to check if
  // any state has changed. If not, no reason to rebuild all the widgets
  // that rely on your state.
  @override
  bool updateShouldNotify(_InheritedStateContainer old) => true;
}

class MyApp extends StatelessWidget {
  // This widget is the root of your application.
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
        //title: 'Mobile Trojan Manager',
        theme: ThemeData(primarySwatch: Colors.brown),
        home: DefaultTabController(
            length: 3,
            child: Scaffold(
              appBar: AppBar(
                bottom: TabBar(
                  tabs: [
                    Tab(icon: Icon(Icons.cloud)),
                    Tab(icon: Icon(Icons.people)),
                    Tab(icon: Icon(Icons.person)),
                  ],
                ),
                title: Text('Mobile Trojan Manager'),
              ),
              body: TabBarView(
                children: [Connect(), LsUser(), AddUser()],
              ),
            ))
        //Connect(title: 'Mobile Trojan Manager')),

        );
  }
}

class AddUser extends StatefulWidget {
  @override
  AddUserState createState() {
    return AddUserState();
  }
}

class AddUserState extends State<AddUser> {
  bool isLoading = false;
  TextEditingController usernameCtl = TextEditingController();
  TextEditingController passwordCtl = TextEditingController();
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  @override
  Widget build(BuildContext context) {
    
    return Scaffold(
        floatingActionButton: Builder(
            builder: (context) => Container(
                    child: FloatingActionButton(
                  heroTag: 'addBtn',
                  backgroundColor: Colors.amber,
                  onPressed: () async {
                    final FormState form = _formKey.currentState;
                    if(!form.validate()){
                          return;
                    }
                        
                    setState(() {
                      isLoading = true;
                    });
                    Service service = StateContainer.of(context).service;
                    List added =
                        await service.addUser(usernameCtl.text, passwordCtl.text);
                    setState(() {
                      isLoading = false;
                    });
                    Scaffold.of(context).showSnackBar(SnackBar(
                      duration: new Duration(seconds: 2),
                      content: added[0] == 0
                          ? Text('User added successfully.',
                              textAlign: TextAlign.center)
                          : Text('${added[1]}',
                              textAlign: TextAlign.center),
                    ));
                  },
                  child: Icon(Icons.add),
                ))),
        appBar: AppBar(
          title: Text('Add User'),
        ),
        body: Container(
            height: MediaQuery.of(context).size.height,
            decoration: BoxDecoration(
              color: Colors.white,
            ),
            child: isLoading
                ? Center(
                    child: CircularProgressIndicator(),
                  )
                : Form(
                  key: _formKey,
                  child:Column(
                    children: [
                      Padding(
                        child: TextFormField(
                          autovalidate: true,
                          controller: usernameCtl,
                          decoration: const InputDecoration(
                            icon: Icon(Icons.account_box),
                            hintText: 'Jack chen',
                            labelText: 'Username',
                          ),
                          onSaved: (String value) {
                            // This optional block of code can be used to run
                            // code when the user saves the form.
                          },
                          validator: validateUsername,
                        ),
                        padding: EdgeInsets.fromLTRB(10.0, 5.0, 10.0, 5.0),
                      ),
                      Padding(
                        child: TextFormField(
                          controller: passwordCtl,
                          decoration: const InputDecoration(
                            icon: Icon(Icons.lock),
                            hintText: 'abcde',
                            labelText: 'Password',
                          ),
                          onSaved: (String value) {
                            // This optional block of code can be used to run
                            // code when the user saves the form.
                          },
                          validator: (String value) {
                            return null;
                          },
                        ),
                        padding: EdgeInsets.fromLTRB(10.0, 5.0, 10.0, 5.0),
                      ),
                    ],
                  ))));
  }
}

class LsUser extends StatefulWidget {
  @override
  LsUserState createState() {
    return LsUserState();
  }
}

class LsUserState extends State<LsUser> {
  String username;
  bool isLoading = false;
  bool loadedInitially = false;
  List users = [];
  TextEditingController kwCtl = TextEditingController();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Fetch every user as soon as the tab is first displayed so the list is
    // populated without requiring a search or a pull-to-refresh.
    if (!loadedInitially) {
      loadedInitially = true;
      findUser(kwCtl.text);
    }
  }

  findUser(keyword) async {
    Service service = StateContainer.of(context).service;
    List list = await service.findUser(keyword);
    if (!mounted) {
      return;
    }
    if (list[0] == 1) {
      setState(() {
        users = [];
      });
      Scaffold.of(context).showSnackBar(SnackBar(
        duration: new Duration(seconds: 2),
        content: Text('${list[1]}', textAlign: TextAlign.center),
      ));
    } else {
      setState(() {
        users = list[1];
      });
    }
  }

  SearchBar searchBar;

  AppBar buildAppBar(BuildContext context) {
    return new AppBar(
        title: new Text('Users'),
        actions: [searchBar.getSearchAction(context)]);
  }

  LsUserState() {
    searchBar = SearchBar(
        controller: kwCtl,
        showClearButton: true,
        clearOnSubmit: false,
        inBar: false,
        setState: setState,
        onSubmitted: findUser,
        buildDefaultAppBar: buildAppBar);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
        appBar: searchBar.build(context),
        body: Container(
            width: MediaQuery.of(context).size.width,
            height: MediaQuery.of(context).size.height,
            child: Center(
                child: RefreshIndicator(
              onRefresh: () async {
                 await findUser(kwCtl.text);

              },
              child: ListView.builder(
                itemCount: users.length,
                itemBuilder: (context, index) {
                  final User user = users[index];
                  return ListTile(
                    title: Text('${user.username}',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(expiryLabel(user)),
                    trailing: Icon(Icons.chevron_right),
                    onTap: () async {
                      final User updated = await Navigator.of(context).push(
                        MaterialPageRoute<User>(
                            builder: (context) => UserDetail(user: user)),
                      );
                      if (updated != null && mounted) {
                        setState(() {
                          users[index] = updated;
                        });
                      }
                    },
                  );
                },
              ),
            ))));
  }
}

String expiryLabel(User user) {
  final DateTime expiry = user.expiry;
  if (expiry == null) {
    return 'Expiry unknown';
  }
  final DateTime local = expiry.toLocal();
  final String date = '${local.year}-'
      '${local.month.toString().padLeft(2, '0')}-'
      '${local.day.toString().padLeft(2, '0')}';
  return user.isExpired ? 'Expired $date' : 'Expires $date';
}

class UserDetail extends StatefulWidget {
  final User user;

  UserDetail({Key key, @required this.user}) : super(key: key);

  @override
  UserDetailState createState() {
    return UserDetailState();
  }
}

class UserDetailState extends State<UserDetail> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final GlobalKey<FormState> _renewKey = GlobalKey<FormState>();
  final GlobalKey<FormState> _passwordKey = GlobalKey<FormState>();
  TextEditingController monthsCtl = TextEditingController(text: '1');
  TextEditingController passwordCtl = TextEditingController();
  User user;
  bool changed = false;
  bool renewing = false;
  bool resetting = false;

  @override
  void initState() {
    super.initState();
    user = widget.user;
  }

  @override
  void dispose() {
    monthsCtl.dispose();
    passwordCtl.dispose();
    super.dispose();
  }

  void showMessage(String message) {
    _scaffoldKey.currentState.showSnackBar(SnackBar(
      duration: new Duration(seconds: 2),
      content: Text(message, textAlign: TextAlign.center),
    ));
  }

  Future<void> renew() async {
    if (!_renewKey.currentState.validate()) {
      return;
    }
    final int months = int.parse(monthsCtl.text.trim());
    setState(() {
      renewing = true;
    });
    Service service = StateContainer.of(context).service;
    List result = await service.extendUser(user.id, months);
    if (!mounted) {
      return;
    }
    setState(() {
      renewing = false;
      if (result[0] == 0) {
        user = result[1];
        changed = true;
      }
    });
    showMessage(result[0] == 0
        ? '${user.username} has been renewed for $months month(s).'
        : '${result[1]}');
  }

  Future<void> resetPassword() async {
    if (!_passwordKey.currentState.validate()) {
      return;
    }
    setState(() {
      resetting = true;
    });
    Service service = StateContainer.of(context).service;
    List result = await service.resetPassword(user.id, passwordCtl.text);
    if (!mounted) {
      return;
    }
    setState(() {
      resetting = false;
      if (result[0] == 0) {
        passwordCtl.clear();
      }
    });
    showMessage(
        result[0] == 0 ? 'Password reset successfully.' : '${result[1]}');
  }

  @override
  Widget build(BuildContext context) {
    final bool busy = renewing || resetting;
    return WillPopScope(
        onWillPop: () async {
          Navigator.of(context).pop(changed ? user : null);
          return false;
        },
        child: Scaffold(
            key: _scaffoldKey,
            appBar: AppBar(
              title: Text(user.username ?? 'User'),
            ),
            body: SingleChildScrollView(
                padding: EdgeInsets.fromLTRB(10.0, 5.0, 10.0, 5.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    ListTile(
                      leading: Icon(Icons.account_box),
                      title: Text(user.username ?? ''),
                      subtitle: Text(expiryLabel(user)),
                    ),
                    Divider(),
                    Padding(
                      padding: EdgeInsets.fromLTRB(0.0, 10.0, 0.0, 0.0),
                      child: Text('Renew expiration',
                          style: Theme.of(context).textTheme.title),
                    ),
                    Form(
                      key: _renewKey,
                      child: TextFormField(
                        controller: monthsCtl,
                        enabled: !busy,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          icon: Icon(Icons.calendar_today),
                          labelText: 'Month quantity',
                        ),
                        validator: (String value) {
                          final int months = int.tryParse(value.trim());
                          if (months == null || months < 1 || months > 255) {
                            return 'Enter a number of months from 1 to 255';
                          }
                          return null;
                        },
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(0.0, 10.0, 0.0, 0.0),
                      child: RaisedButton.icon(
                        color: Colors.green,
                        textColor: Colors.white,
                        icon: renewing
                            ? SizedBox(
                                width: 16.0,
                                height: 16.0,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2.0,
                                    valueColor:
                                        AlwaysStoppedAnimation(Colors.white)))
                            : Icon(Icons.autorenew),
                        label: Text('Renew'),
                        onPressed: busy ? null : renew,
                      ),
                    ),
                    Divider(),
                    Padding(
                      padding: EdgeInsets.fromLTRB(0.0, 10.0, 0.0, 0.0),
                      child: Text('Reset password',
                          style: Theme.of(context).textTheme.title),
                    ),
                    Form(
                      key: _passwordKey,
                      child: TextFormField(
                        controller: passwordCtl,
                        enabled: !busy,
                        obscureText: true,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          icon: Icon(Icons.lock),
                          labelText: 'New password',
                          helperText: 'Numbers only',
                        ),
                        validator: (String value) {
                          return RegExp(r'^[0-9]+$').hasMatch(value)
                              ? null
                              : 'Enter a numeric password.';
                        },
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.fromLTRB(0.0, 10.0, 0.0, 0.0),
                      child: RaisedButton.icon(
                        color: Colors.amber,
                        icon: resetting
                            ? SizedBox(
                                width: 16.0,
                                height: 16.0,
                                child: CircularProgressIndicator(
                                    strokeWidth: 2.0))
                            : Icon(Icons.vpn_key),
                        label: Text('Reset password'),
                        onPressed: busy ? null : resetPassword,
                      ),
                    ),
                  ],
                ))));
  }
}

class Connect extends StatefulWidget {
  Connect({Key key, this.title}) : super(key: key);

  // This widget is the home page of your application. It is stateful, meaning
  // that it has a State object (defined below) that contains fields that affect
  // how it looks.

  // This class is the configuration for the state. It holds the values (in this
  // case the title) provided by the parent (in this case the App widget) and
  // used by the build method of the State. Fields in a Widget subclass are
  // always marked "final".

  final String title;
  @override
  ConnectState createState() {
    return ConnectState();
  }
}

class ConnectState extends State<Connect>
    with AutomaticKeepAliveClientMixin<Connect> {
  int connected = 0;
  final SettingsStore settingsStore = SettingsStore();
  TextEditingController serverUrlCtl = TextEditingController();
  TextEditingController usernameCtl = TextEditingController();
  TextEditingController passwordCtl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _restoreSettings();
  }

  Future<void> _restoreSettings() async {
    final List result = await settingsStore.load();
    if (!mounted || result[0] != 0) {
      return;
    }
    final ConnectionSettings settings = result[1];
    setState(() {
      if (serverUrlCtl.text.isEmpty) {
        serverUrlCtl.text = settings.serverUrl;
      }
      if (usernameCtl.text.isEmpty) {
        usernameCtl.text = settings.username;
      }
      if (passwordCtl.text.isEmpty) {
        passwordCtl.text = settings.password;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    Service service = StateContainer.of(context).service;

    return Scaffold(
        floatingActionButton: Builder(
            builder: (context) => Container(
                  child: FloatingActionButton(
                    heroTag: "connectBtn",
                    backgroundColor:
                        connected == 1 ? Colors.amber : Colors.green,
                    onPressed: () async {
                      List result;
                      switch (connected) {
                        case 0:
                          final String usernameError =
                              validateUsername(usernameCtl.text);
                          if (usernameError != null) {
                            Scaffold.of(context).showSnackBar(SnackBar(
                              content: Text('Username: $usernameError'),
                            ));
                            return;
                          }
                          result = await service.connect(
                              serverUrlCtl.text,
                              usernameCtl.text,
                              passwordCtl.text);
                          setState(() {
                            if (result[0] == 0) {
                              connected = 1;
                            }
                          });
                          if (result[0] != 0) {
                            Scaffold.of(context).showSnackBar(SnackBar(
                              content: Text('${result[1]}'),
                            ));
                            break;
                          }
                          final List saved =
                              await settingsStore.save(ConnectionSettings(
                            serverUrl: serverUrlCtl.text.trim(),
                            username: usernameCtl.text,
                            password: passwordCtl.text,
                          ));
                          if (saved[0] != 0) {
                            Scaffold.of(context).showSnackBar(SnackBar(
                              content: Text('${saved[1]}'),
                            ));
                          }
                          break;
                        case 1:
                          result = await service.close();
                          if (result[0] == 0) {
                            setState(() {
                              connected = 0;
                            });
                          } else {
                            Scaffold.of(context).showSnackBar(SnackBar(
                              content: Text('${result[1]}'),
                            ));
                          }
                          break;
                      }
                    },
                    child: connected == 1
                        ? Icon(Icons.pause)
                        : Icon(Icons.play_arrow),
                  ),
                )),
        appBar: AppBar(
          title: Text('REST API'),
        ),
        body: Container(
          child: SingleChildScrollView(child:Column(
          children: <Widget>[
            Padding(
              child: TextFormField(
                controller: serverUrlCtl,
                keyboardType: TextInputType.url,
                decoration: const InputDecoration(
                  icon: Icon(Icons.link),
                  hintText: 'https://manager.example.com/api',
                  labelText: 'Server URL',
                ),
              ),
              padding: EdgeInsets.fromLTRB(10.0, 5.0, 10.0, 5.0),
            ),
            Padding(
              child: TextFormField(
                autovalidate: true,
                controller: usernameCtl,
                decoration: const InputDecoration(
                  icon: Icon(Icons.person),
                  hintText: 'username',
                  labelText: 'Username',
                ),
                validator: validateUsername,
              ),
              padding: EdgeInsets.fromLTRB(10.0, 5.0, 10.0, 5.0),
            ),
            Padding(
              child: TextFormField(
                obscureText: true,
                controller: passwordCtl,
                decoration: const InputDecoration(
                  icon: Icon(Icons.lock),
                  hintText: 'password',
                  labelText: 'Password',
                ),
              ),
              padding: EdgeInsets.fromLTRB(10.0, 5.0, 10.0, 5.0),
            ),
          ],
        ))));
  }

  @override
  bool get wantKeepAlive => true;
}
