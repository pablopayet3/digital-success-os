@IsTest
private class HandoffReplyControllerTest {
    @IsTest
    static void readsAndCompletesAHandoff() {
        Account a = new Account(Name = 'Test account (synthetic)');
        insert a;
        Task t = new Task(
            Subject = '[TASK-00001] Agent handoff',
            Description = 'DRAFT REPLY TO THE CUSTOMER (CHECK, EDIT, SEND)\n\nHi,\n\nThanks.',
            Status = 'Not Started',
            WhatId = a.Id
        );
        insert t;

        HandoffReplyController.Handoff h = HandoffReplyController.getHandoff(t.Id);
        System.assertEquals('Not Started', h.status);
        System.assertEquals('Test account (synthetic)', h.accountName);

        Test.startTest();
        HandoffReplyController.sendAndComplete(t.Id, 'Hi, here is the price.', 'expansion_opportunity');
        Test.stopTest();

        Task done = [SELECT Status, Description FROM Task WHERE Id = :t.Id];
        System.assertEquals('Completed', done.Status);
        System.assert(done.Description.contains('Outcome: expansion opportunity'));
        System.assertEquals(1, [SELECT COUNT() FROM Task WHERE WhatId = :a.Id AND TaskSubtype = 'Email']);
    }

    @IsTest
    static void refusesAnEmptyReply() {
        Account a = new Account(Name = 'Test account (synthetic)');
        insert a;
        Task t = new Task(Subject = 'x', Status = 'Not Started', WhatId = a.Id);
        insert t;
        try {
            HandoffReplyController.sendAndComplete(t.Id, '  ', 'resolved');
            System.assert(false, 'An empty reply must be refused');
        } catch (AuraHandledException e) {
            System.assert(true);
        }
    }
}
