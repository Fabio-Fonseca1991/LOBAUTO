/**
 * Supplies the Lobauto Experience Cloud navbar (lobautoNavbar LWC) with the
 * site's Navigation Menu as a nested tree, so the LWC can render top-level
 * links plus a mega-menu panel for items that have children.
 *
 * Reads the NavigationMenuItem sObject directly (Label, Target, Type, Status,
 * ParentId, Position, AccessRestriction) rather than Connect API, which keeps
 * the hierarchy (ParentId) reliable and avoids Connect API enum coupling.
 *
 * Guest access: for logged-out visitors the site's Guest User Profile needs
 * Read on NavigationMenuItem and NavigationLinkSet plus Apex class access to
 * this class. Without that the wire just returns an empty list and the navbar
 * renders with no links.
 */
public with sharing class LobautoNavigationController {
    @AuraEnabled(cacheable=true)
    public static List<MenuNode> getNavigationItems(String menuName, Boolean publishedOnly) {
        return loadMenu(Network.getNetworkId(), menuName, publishedOnly);
    }

    @TestVisible
    private static List<MenuNode> loadMenu(Id networkId, String menuName, Boolean publishedOnly) {
        if (networkId == null || String.isBlank(menuName)) {
            return new List<MenuNode>();
        }

        String status = (publishedOnly == false) ? 'Draft' : 'Live';

        // Match on either the API name or the display label: Experience Builder
        // shows the label ("Default Navigation") while the record's DeveloperName
        // is the underscored form ("Default_Navigation"), and the navbar's
        // design property can legitimately hold either.
        String underscored = menuName.replace(' ', '_');
        List<NavigationLinkSet> linkSets = [
            SELECT Id
            FROM NavigationLinkSet
            WHERE
                NetworkId = :networkId
                AND (DeveloperName = :menuName
                OR DeveloperName = :underscored
                OR MasterLabel = :menuName)
            LIMIT 1
        ];
        if (linkSets.isEmpty()) {
            return new List<MenuNode>();
        }

        List<NavigationMenuItem> items = [
            SELECT Id, Label, Target, Type, AccessRestriction, ParentId, Position
            FROM NavigationMenuItem
            WHERE NavigationLinkSetId = :linkSets[0].Id AND Status = :status
            ORDER BY Position ASC
        ];

        return buildTree(items);
    }

    @TestVisible
    private static List<MenuNode> buildTree(List<NavigationMenuItem> items) {
        Map<Id, MenuNode> byId = new Map<Id, MenuNode>();
        for (NavigationMenuItem item : items) {
            byId.put(item.Id, new MenuNode(item));
        }

        List<MenuNode> roots = new List<MenuNode>();
        for (NavigationMenuItem item : items) {
            MenuNode node = byId.get(item.Id);
            if (item.ParentId != null && byId.containsKey(item.ParentId)) {
                byId.get(item.ParentId).subMenu.add(node);
            } else {
                roots.add(node);
            }
        }
        return roots;
    }

    public class MenuNode {
        @AuraEnabled
        public String id;
        @AuraEnabled
        public String label;
        @AuraEnabled
        public String type;
        @AuraEnabled
        public String target;
        @AuraEnabled
        public Boolean openInExternalTab;
        @AuraEnabled
        public Boolean loginRequired;
        @AuraEnabled
        public List<MenuNode> subMenu;

        public MenuNode() {
            this.subMenu = new List<MenuNode>();
        }

        public MenuNode(NavigationMenuItem item) {
            this.id = item.Id;
            this.label = item.Label;
            this.type = item.Type;
            this.target = item.Target;
            this.loginRequired = (item.AccessRestriction == 'LoginRequired');
            this.openInExternalTab = (item.Type == 'ExternalLink');
            this.subMenu = new List<MenuNode>();
        }
    }
}
