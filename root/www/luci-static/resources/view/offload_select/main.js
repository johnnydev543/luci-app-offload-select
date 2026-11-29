'use strict';
'require view';
'require form';
'require fs';
'require poll';
'require uci';
'require tools.widgets as widgets';

return view.extend({
	load: function() {
		return uci.load('network');
	},

	render: function() {
		var m, s, o;

		m = new form.Map('offload_select', _('Offload Select'),
			_('Offload traffic of every network that is not excluded. Keep "Flow offloading type" on the firewall page set to None, otherwise these settings have no effect.'));

		s = m.section(form.NamedSection, 'main', 'offload_select');
		s.addremove = false;

		o = s.option(form.Flag, 'enabled', _('Enable'),
			_('When disabled, nothing is offloaded.'));
		o.rmempty = false;

		o = s.option(form.Flag, 'hw', _('Hardware offloading'),
			_('When off, only software offloading is used.'));
		o.rmempty = false;

		o = s.option(form.MultiValue, 'exclude', _('Excluded networks'),
			_('Traffic to or from a selected network is not offloaded, neither in software nor in hardware. Select networks where Wi-Fi clients roam between access points. Selecting none offloads everything.'));
		uci.sections('network', 'interface').forEach(function(sec) {
			var name = sec['.name'];

			if (name != 'loopback')
				o.value(name, sec.device ? '%s (%s)'.format(name, sec.device) : name);
		});

		o = s.option(widgets.DeviceSelect, 'device', _('Flowtable devices'),
			_('Normally only the WAN and wired ports. Do not select Wi-Fi or bridge devices.'));
		o.multiple = true;
		o.noaliases = true;
		o.nobridges = true;
		o.rmempty = false;

		return m.render().then(function(node) {
			var output = E('pre', { 'style': 'white-space: pre-wrap' }, [ _('Loading…') ]);

			poll.add(function() {
				return fs.exec('/usr/libexec/offload-select', [ 'status' ]).then(function(res) {
					output.textContent = res.stdout || res.stderr || '';
				}).catch(function(err) {
					output.textContent = err.message;
				});
			}, 5);

			return E([], [
				node,
				E('div', { 'class': 'cbi-section' }, [
					E('h3', {}, [ _('Current status') ]),
					output
				])
			]);
		});
	}
});
