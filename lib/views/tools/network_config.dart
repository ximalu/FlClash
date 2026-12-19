import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/views/config/general.dart' as general;
import 'package:fl_clash/views/config/network.dart' as net;
import 'package:fl_clash/views/resources.dart';
import 'package:fl_clash/widgets/widgets.dart';
import 'package:flutter/material.dart';

class NetworkConfigPage extends StatelessWidget {
  const NetworkConfigPage({super.key});

  @override
  Widget build(BuildContext context) {
    final appLocalizations = context.appLocalizations;
    return BaseScaffold(
      title: appLocalizations.networkConfig,
      body: generateListView([
        ...generateSection(
          title: appLocalizations.networkSectionProxy,
          isFirst: true,
          items: [
            if (system.isAndroid) ...[
              const net.VPNItem(),
              const net.VpnSystemProxyItem(),
              const net.BypassDomainItem(),
              const net.AllowBypassItem(),
              const net.Ipv6Item(),
              const net.DNSHijackingItem(),
            ],
            if (system.isDesktop) ...[
              const net.SystemProxyItem(),
              const net.BypassDomainItem(),
            ],
          ],
        ),
        ...generateSection(
          title: appLocalizations.networkSectionRouteStack,
          items: [
            if (!system.isDesktop) ...[
              const net.TunStackItem(),
              const net.RouteModeItem(),
              const net.RouteAddressItem(),
            ],
            if (system.isDesktop) ...[
              const net.TUNItem(),
              if (system.isMacOS) const net.AutoSetSystemDnsItem(),
              const net.TunStackItem(),
            ],
          ],
        ),
        ...generateSection(
          title: appLocalizations.networkSectionLocalPorts,
          items: const [
            general.PortItem(),
            general.AllowLanItem(),
          ],
        ),
        ...generateSection(
          title: appLocalizations.networkSectionConnection,
          items: [
            const general.UnifiedDelayItem(),
            const general.FindProcessItem(),
            const general.TcpConcurrentItem(),
            if (system.isDesktop) const general.KeepAliveIntervalItem(),
            const general.TestUrlItem(),
          ],
        ),
        ...generateSection(
          title: appLocalizations.networkSectionIdentity,
          items: const [
            general.UaItem(),
            general.Ipv6Item(),
          ],
        ),
        ...generateSection(
          title: appLocalizations.networkSectionData,
          items: const [
            general.GeodataLoaderItem(),
          ],
        ),
        const GeoOptionsSection(),
        const GeoResourcesSection(),
        ...generateSection(
          title: appLocalizations.networkSectionControl,
          items: const [
            general.ExternalControllerItem(),
          ],
        ),
      ]),
    );
  }
}
