@IsTest
private class LobautoNavigationControllerTest {
    private static Id fakeId(Schema.SObjectType type, Integer index) {
        String prefix = type.getDescribe().getKeyPrefix();
        // 15-char Ids are not checksum-validated, unlike the 18-char form.
        return Id.valueOf(prefix + String.valueOf(index).leftPad(12, '0'));
    }

    private static NavigationMenuItem item(Id recId, String label, String type, String target, Id parentId) {
        Map<String, Object> raw = new Map<String, Object>{
            'attributes' => new Map<String, Object>{ 'type' => 'NavigationMenuItem' },
            'Id' => recId,
            'Label' => label,
            'Type' => type,
            'Target' => target
        };
        if (parentId != null) {
            raw.put('ParentId', parentId);
        }
        return (NavigationMenuItem) JSON.deserialize(JSON.serialize(raw), NavigationMenuItem.class);
    }

    @IsTest
    static void buildsNestedTree() {
        Id standsId = fakeId(NavigationMenuItem.SObjectType, 1);
        Id newCarsId = fakeId(NavigationMenuItem.SObjectType, 2);
        Id usedCarsId = fakeId(NavigationMenuItem.SObjectType, 3);
        Id fleetsId = fakeId(NavigationMenuItem.SObjectType, 4);

        List<NavigationMenuItem> items = new List<NavigationMenuItem>{
            item(standsId, 'Stands', 'MenuLabel', null, null),
            item(newCarsId, 'New', 'InternalLink', '/new', standsId),
            item(usedCarsId, 'Used', 'InternalLink', '/used', standsId),
            item(fleetsId, 'Fleets', 'ExternalLink', 'https://fleets.example.com', null)
        };

        Test.startTest();
        List<LobautoNavigationController.MenuNode> roots = LobautoNavigationController.buildTree(items);
        Test.stopTest();

        System.assertEquals(2, roots.size(), 'Two top-level nodes expected');
        LobautoNavigationController.MenuNode stands = roots[0];
        System.assertEquals('Stands', stands.label);
        System.assertEquals(2, stands.subMenu.size(), 'Stands should have two children');
        System.assertEquals('/new', stands.subMenu[0].target);

        LobautoNavigationController.MenuNode fleets = roots[1];
        System.assertEquals(true, fleets.openInExternalTab, 'External link opens in new tab');
    }

    @IsTest
    static void returnsEmptyWhenNoNetworkOrMenu() {
        Id fakeNetworkId = fakeId(Network.SObjectType, 9);

        Test.startTest();
        // No network context -> guard returns empty
        List<LobautoNavigationController.MenuNode> noNetwork = LobautoNavigationController.getNavigationItems(
            'Default Navigation',
            true
        );
        // Blank menu name -> guard returns empty
        List<LobautoNavigationController.MenuNode> blank = LobautoNavigationController.loadMenu(
            fakeNetworkId,
            '',
            true
        );
        // Valid-looking args but no matching NavigationLinkSet -> query path, empty
        List<LobautoNavigationController.MenuNode> liveMiss = LobautoNavigationController.loadMenu(
            fakeNetworkId,
            'Default Navigation',
            true
        );
        List<LobautoNavigationController.MenuNode> draftMiss = LobautoNavigationController.loadMenu(
            fakeNetworkId,
            'Default Navigation',
            false
        );
        Test.stopTest();

        System.assertEquals(0, noNetwork.size());
        System.assertEquals(0, blank.size());
        System.assertEquals(0, liveMiss.size());
        System.assertEquals(0, draftMiss.size());
    }
}
